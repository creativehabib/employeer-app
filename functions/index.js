const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();

async function getUserTokens(uid) {
  if (!uid) return [];
  const snap = await db.collection("user_tokens").doc(uid).get();
  if (!snap.exists) return [];
  const tokens = snap.data()?.tokens;
  return Array.isArray(tokens) ? tokens.filter((t) => typeof t === "string" && t.length > 0) : [];
}

async function cleanupInvalidTokens(uid, tokens, response) {
  const invalid = [];
  response.responses.forEach((res, idx) => {
    if (!res.success) {
      const code = res.error?.code || "";
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        invalid.push(tokens[idx]);
      }
    }
  });
  if (invalid.length > 0) {
    await db.collection("user_tokens").doc(uid).set(
      {
        tokens: admin.firestore.FieldValue.arrayRemove(...invalid),
      },
      { merge: true }
    );
  }
}

/**
 * Triggers a high-priority data-only FCM message when a new call document is
 * created in `calls/{callId}` so the callee's closed/locked Android app wakes
 * up and shows the full-screen incoming call UI + default system ringtone.
 */
exports.onIncomingCall = onDocumentCreated("calls/{callId}", async (event) => {
  const call = event.data?.data();
  if (!call || call.status !== "ringing") return;

  const calleeId = call.calleeId;
  const tokens = await getUserTokens(calleeId);
  if (tokens.length === 0) return;

  const payload = {
    tokens,
    data: {
      type: "incoming_call",
      callId: event.params.callId,
      callerId: String(call.callerId || ""),
      callerName: String(call.callerName || "Colleague"),
      callerPhoto: String(call.callerPhoto || ""),
      calleeId: String(calleeId || ""),
      isVideo: call.isVideo ? "true" : "false",
    },
    android: {
      priority: "high",
      ttl: 45 * 1000,
    },
  };

  const response = await messaging.sendEachForMulticast(payload);
  await cleanupInvalidTokens(calleeId, tokens, response);
});

/**
 * Dismisses the callee's ringing UI if the caller cancels or the call ends.
 */
exports.onCallUpdated = onDocumentUpdated("calls/{callId}", async (event) => {
  const before = event.data?.before?.data();
  const after = event.data?.after?.data();
  if (!before || !after) return;
  if (before.status === "ringing" && after.status !== "ringing") {
    const tokens = await getUserTokens(after.calleeId);
    if (tokens.length === 0) return;
    const response = await messaging.sendEachForMulticast({
      tokens,
      data: {
        type: "call_ended",
        callId: event.params.callId,
      },
      android: { priority: "high" },
    });
    await cleanupInvalidTokens(after.calleeId, tokens, response);
  }
});

/**
 * Sends a high-priority notification when a new chat message is created in
 * `chats/{chatId}/messages/{messageId}`.
 */
exports.onChatMessageCreated = onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (event) => {
    const msg = event.data?.data();
    if (!msg) return;

    const chatId = event.params.chatId;
    const senderId = msg.senderId;
    const chatSnap = await db.collection("chats").doc(chatId).get();
    if (!chatSnap.exists) return;

    const participants = chatSnap.data()?.participants || [];
    const recipientIds = participants.filter((uid) => uid && uid !== senderId);
    if (recipientIds.length === 0) return;

    const preview =
      msg.type === "voice"
        ? "🎤 Voice message"
        : String(msg.text || "New message").slice(0, 120);
    const senderName = String(msg.senderName || "Colleague");

    for (const recipientId of recipientIds) {
      const tokens = await getUserTokens(recipientId);
      if (tokens.length === 0) continue;

      const response = await messaging.sendEachForMulticast({
        tokens,
        notification: {
          title: senderName,
          body: preview,
        },
        data: {
          type: "chat_message",
          chatId,
          senderId: String(senderId || ""),
          senderName,
          body: preview,
        },
        android: {
          priority: "high",
          notification: {
            channelId: "chat_messages_channel",
            sound: "default",
          },
        },
      });
      await cleanupInvalidTokens(recipientId, tokens, response);
    }
  }
);
