import {
  collection,
  doc,
  getDocFromServer,
  onSnapshot,
  orderBy,
  query,
  serverTimestamp,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';
import { db } from './firebase';

function isoTime(value) {
  if (value?.toDate) return value.toDate().toISOString();
  if (value instanceof Date) return value.toISOString();
  return new Date().toISOString();
}

export async function hasActiveShopMembership(shopId, sellerUid) {
  const membership = await getDocFromServer(
    doc(db, 'shops', shopId, 'members', sellerUid),
  );
  const data = membership.data();
  return {
    exists: membership.exists(),
    active: data?.active,
    activeType: typeof data?.active,
    projectId: db.app.options.projectId,
  };
}

export function watchSellerConversations(shopId, onData, onError) {
  const conversations = collection(db, 'shops', shopId, 'conversations');
  return onSnapshot(query(conversations, orderBy('lastMessageAt', 'desc')), (snapshot) => {
    onData(snapshot.docs.map((item) => {
      const data = item.data();
      return {
        ...data,
        buyerUid: item.id,
        buyerName: data.buyerName || data.buyerEmail || 'Pet Parent',
        buyerEmail: data.buyerEmail || '',
        lastMessageAt: isoTime(data.lastMessageAt),
      };
    }));
  }, onError);
}

export function watchSellerConversationMessages(shopId, buyerUid, onData, onError) {
  const messages = collection(db, 'shops', shopId, 'conversations', buyerUid, 'messages');
  return onSnapshot(query(messages, orderBy('createdAt', 'asc')), (snapshot) => {
    onData(snapshot.docs.map((item) => ({
      ...item.data(),
      id: item.id,
      createdAt: isoTime(item.data().createdAt),
    })));
  }, onError);
}

export async function markSellerConversationRead(shopId, buyerUid) {
  await updateDoc(doc(db, 'shops', shopId, 'conversations', buyerUid), {
    sellerUnreadCount: 0,
    sellerLastReadAt: serverTimestamp(),
  });
}

export async function sendSellerMessage({ shopId, buyerUid, user, text }) {
  const cleanText = text.trim();
  if (!cleanText || cleanText.length > 1000) {
    throw new Error('Messages must contain 1 to 1,000 characters.');
  }
  const conversation = doc(db, 'shops', shopId, 'conversations', buyerUid);
  const message = doc(collection(conversation, 'messages'));
  const batch = writeBatch(db);
  batch.set(conversation, {
    shopId,
    buyerUid,
    lastMessage: cleanText,
    lastMessageAt: serverTimestamp(),
    lastMessageSender: 'shop',
    buyerUnreadCount: 1,
    sellerUnreadCount: 0,
  }, { merge: true });
  batch.set(message, {
    senderUid: user.uid,
    senderRole: 'shop',
    text: cleanText,
    productId: null,
    createdAt: serverTimestamp(),
  });
  await batch.commit();
}
