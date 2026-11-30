import { initializeApp } from 'firebase/app';
import { browserSessionPersistence, initializeAuth, GoogleAuthProvider } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';

const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'AIzaSyBYPnG6csdWgcnWfD_hSf0VBOBC1xmkq9Y',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:771368369773:web:1a59912e978c001b400964',
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '771368369773',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'daily-tail-5c9ff',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'daily-tail-5c9ff.firebaseapp.com',
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'daily-tail-5c9ff.firebasestorage.app',
  measurementId: import.meta.env.VITE_FIREBASE_MEASUREMENT_ID || 'G-JYVPX58HZX',
};

const app = initializeApp(firebaseConfig);
export const auth = initializeAuth(app, { persistence: browserSessionPersistence });
export const db = getFirestore(app);
export const googleProvider = new GoogleAuthProvider();
