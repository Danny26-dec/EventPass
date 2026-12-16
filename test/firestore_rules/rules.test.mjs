import { randomBytes } from 'node:crypto';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteApp, initializeApp } from 'firebase/app';
import {
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  getAuth,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import {
  collection,
  collectionGroup,
  writeBatch,
  deleteDoc,
  connectFirestoreEmulator,
  doc,
  getFirestore,
  getDoc,
  getDocs,
  runTransaction,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const projectId = 'demo-eventpass';
let testEnvironment;
let clientApp;
let auth;
let firestore;

const publishedEvent = (capacity = 2) => ({
  title: 'Festival de prueba',
  category: 'Música',
  description: 'Evento local para validar reglas.',
  imageUrl: 'https://example.test/event.jpg',
  venue: 'La Paz',
  startsAt: '2027-06-10T18:00:00.000',
  capacity,
  reservedCount: 0,
  latitude: -16.5,
  longitude: -68.15,
  organizerId: 'organizer-1',
  status: 'published',
});

async function seedUser(uid, role) {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'users', uid), {
      email: `${uid}@example.test`,
      role,
      createdAt: serverTimestamp(),
    });
  });
}

async function seedEvent(eventId, data = publishedEvent()) {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'events', eventId), data);
  });
}

async function transactReservation({ uid, eventId, expectedCount, nextStatus = 'reserved' }) {
  const db = testEnvironment.authenticatedContext(uid).firestore();
  const eventRef = doc(db, 'events', eventId);
  const reservationRef = doc(db, 'events', eventId, 'reservations', uid);
  return runTransaction(db, async (transaction) => {
    const eventSnapshot = await transaction.get(eventRef);
    const reservationSnapshot = await transaction.get(reservationRef);
    const currentCount = eventSnapshot.data().reservedCount;
    transaction.update(eventRef, { reservedCount: expectedCount });
    if (nextStatus === 'cancelled') {
      transaction.update(reservationRef, {
        status: 'cancelled',
        cancelledAt: serverTimestamp(),
      });
    } else {
      transaction.set(reservationRef, {
        userId: uid,
        eventId,
        status: 'reserved',
        reservedAt: serverTimestamp(),
      });
    }
    return { currentCount, reservationWasPresent: reservationSnapshot.exists() };
  });
}

before(async () => {
  const rules = await readFile(new URL('../../firestore.rules', import.meta.url), 'utf8');
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules,
    },
  });
  clientApp = initializeApp({ apiKey: 'demo-api-key', authDomain: 'localhost', projectId }, 'auth-flow');
  auth = getAuth(clientApp);
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  firestore = getFirestore(clientApp);
  connectFirestoreEmulator(firestore, '127.0.0.1', 8080);
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
  for (const uid of ['p1', 'p2', 'p3']) await seedUser(uid, 'participant');
});
after(async () => {
  await testEnvironment.cleanup();
  await deleteApp(clientApp);
});

test('email registration stores either selected role and allows sign-in', async () => {
  const password = randomBytes(18).toString('base64url');
  for (const role of ['participant', 'organizer']) {
    const email = `${role}-${Date.now()}@example.test`;
    const credential = await createUserWithEmailAndPassword(auth, email, password);
    const profile = doc(firestore, 'users', credential.user.uid);
    await assertSucceeds(setDoc(profile, {
      email,
      role,
      createdAt: serverTimestamp(),
    }));

    await signOut(auth);
    const signedIn = await signInWithEmailAndPassword(auth, email, password);
    const loadedProfile = await assertSucceeds(getDoc(doc(firestore, 'users', signedIn.user.uid)));
    assert.equal(loadedProfile.data().role, role);
    await signOut(auth);
  }
});

test('only the two defined roles can be created, and clients cannot change either role', async () => {
  const participantDb = testEnvironment.authenticatedContext('participant-1').firestore();
  const participantProfile = doc(participantDb, 'users', 'participant-1');
  await assertSucceeds(setDoc(participantProfile, {
    email: 'participant-1@example.test',
    role: 'participant',
    createdAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(participantProfile, { role: 'organizer' }));
  const organizerDb = testEnvironment.authenticatedContext('organizer-1').firestore();
  const organizerProfile = doc(organizerDb, 'users', 'organizer-1');
  await assertSucceeds(setDoc(organizerProfile, {
    email: 'organizer-1@example.test',
    role: 'organizer',
    createdAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(organizerProfile, { role: 'participant' }));
  await assertFails(setDoc(doc(testEnvironment.authenticatedContext('invalid-1').firestore(), 'users', 'invalid-1'), {
    email: 'invalid-1@example.test',
    role: 'invalid',
    createdAt: serverTimestamp(),
  }));
});

test('only an organizer can create events; published events are public and drafts stay private', async () => {
  await seedUser('organizer-1', 'organizer');
  const organizerDb = testEnvironment.authenticatedContext('organizer-1').firestore();
  const draft = { ...publishedEvent(), status: 'draft' };
  await assertSucceeds(setDoc(doc(organizerDb, 'events', 'draft-1'), {
    ...draft,
    status: 'draft',
    createdAt: serverTimestamp(),
  }));
  const participantDb = testEnvironment.authenticatedContext('participant-1').firestore();
  await assertFails(setDoc(doc(participantDb, 'events', 'forbidden'), {
    ...publishedEvent(),
    organizerId: 'participant-1',
  }));
  await assertFails(getDoc(doc(participantDb, 'events', 'draft-1')));
  await assertSucceeds(updateDoc(doc(organizerDb, 'events', 'draft-1'), { status: 'published' }));

  await seedEvent('published-1');
  const anonymousDb = testEnvironment.unauthenticatedContext().firestore();
  await assertSucceeds(getDoc(doc(anonymousDb, 'events', 'published-1')));
  const publicCatalog = await assertSucceeds(getDocs(query(collection(participantDb, 'events'), where('status', '==', 'published'))));
  assert.equal(publicCatalog.size, 2);
  assert.deepEqual(publicCatalog.docs.map((document) => document.data().category).sort(), ['Música', 'Música']);
});

test('reservations are atomic, bounded by capacity, unique while active, and cancellable', async () => {
  await seedEvent('limited', publishedEvent(2));

  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'limited', expectedCount: 1 }));
  await assertSucceeds(transactReservation({ uid: 'p2', eventId: 'limited', expectedCount: 2 }));

  // Capacity is full; a third user cannot create another reservation.
  await assertFails(transactReservation({ uid: 'p3', eventId: 'limited', expectedCount: 3 }));

  await assertSucceeds(transactReservation({
    uid: 'p1',
    eventId: 'limited',
    expectedCount: 1,
    nextStatus: 'cancelled',
  }));
  await assertSucceeds(transactReservation({ uid: 'p3', eventId: 'limited', expectedCount: 2 }));

  await seedUser('organizer-1', 'organizer');
  const organizerDb = testEnvironment.authenticatedContext('organizer-1').firestore();
  const participants = await assertSucceeds(getDocs(collection(organizerDb, 'events', 'limited', 'reservations')));
  assert.equal(participants.size, 3);
});

test('a participant cannot overwrite an active reservation by incrementing the event counter', async () => {
  await seedEvent('roomy', publishedEvent(3));
  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'roomy', expectedCount: 1 }));
  await assertFails(transactReservation({ uid: 'p1', eventId: 'roomy', expectedCount: 2 }));
});

test('reservation fields are restricted and a cancelled reservation can be made again', async () => {
  await seedEvent('repeatable', publishedEvent(3));
  const participantDb = testEnvironment.authenticatedContext('p1').firestore();
  await assertFails(setDoc(doc(participantDb, 'events', 'repeatable', 'reservations', 'p1'), {
    userId: 'p1',
    eventId: 'repeatable',
    status: 'reserved',
    reservedAt: serverTimestamp(),
    privateNote: 'unexpected field',
  }));

  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'repeatable', expectedCount: 1 }));
  await assertSucceeds(transactReservation({
    uid: 'p1',
    eventId: 'repeatable',
    expectedCount: 0,
    nextStatus: 'cancelled',
  }));
  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'repeatable', expectedCount: 1 }));
});

test('only participants can reserve seats', async () => {
  await seedEvent('role-check', publishedEvent(3));
  await seedUser('organizer-1', 'organizer');
  await assertFails(transactReservation({ uid: 'organizer-1', eventId: 'role-check', expectedCount: 1 }));
  await assertFails(transactReservation({ uid: 'unknown', eventId: 'role-check', expectedCount: 1 }));
  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'role-check', expectedCount: 1 }));
});

async function guard(count) {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'adminConfig/access'), { count });
  });
}

function auditEntry(actor, target, kind, from, to) {
  return { actor, target, kind, from, to, at: serverTimestamp() };
}

async function changeRole(actor, target, role, previousRole) {
  const db = testEnvironment.authenticatedContext(actor).firestore();
  return runTransaction(db, async (tx) => {
    const counter = doc(db, 'adminConfig/access');
    const user = doc(db, 'users', target);
    const state = (await tx.get(counter)).data();
    const old = (await tx.get(user)).data();
    const log = doc(collection(db, 'adminAudit'));
    const next = { ...old, role, adminAction: log.id };
    if (previousRole) next.previousRole = previousRole;
    else delete next.previousRole;
    tx.set(user, next);
    tx.update(counter, { count: state.count + (role === 'admin' ? 1 : -1), target, action: log.id });
    tx.set(log, auditEntry(actor, target, 'role', old.role, role));
  });
}

test('admin list and audit permissions, including denial of forged audit entries', async () => {
  await seedUser('admin-1', 'admin');
  const admin = testEnvironment.authenticatedContext('admin-1').firestore();
  const person = testEnvironment.authenticatedContext('p1').firestore();
  await assertSucceeds(getDocs(collection(admin, 'users')));
  await assertSucceeds(getDocs(collectionGroup(admin, 'reservations')));
  await assertFails(getDocs(collection(person, 'users')));
  await assertFails(getDocs(collection(person, 'adminAudit')));
  await assertFails(setDoc(doc(admin, 'adminAudit', 'invented'), auditEntry('admin-1', 'p1', 'role', 'participant', 'admin')));
  await assertFails(updateDoc(doc(person, 'users', 'p1'), { role: 'admin' }));
});

test('granting and revoking administrative permissions preserves the prior role', async () => {
  await seedUser('admin-1', 'admin');
  await seedUser('organizer-1', 'organizer');
  await guard(1);
  const admin = testEnvironment.authenticatedContext('admin-1').firestore();
  await assertFails(updateDoc(doc(admin, 'users', 'organizer-1'), { role: 'admin' }));
  await assertSucceeds(changeRole('admin-1', 'organizer-1', 'admin', 'organizer'));
  await assertSucceeds(changeRole('admin-1', 'organizer-1', 'organizer'));
  assert.equal((await getDocs(collection(admin, 'adminAudit'))).size, 2);
  assert.equal((await getDoc(doc(admin, 'adminConfig/access'))).data().count, 1);
});

test('simultaneous administrative revocations cannot remove both administrators', async () => {
  await seedUser('admin-1', 'admin');
  await seedUser('admin-2', 'admin');
  await guard(2);
  const results = await Promise.allSettled([
    changeRole('admin-1', 'admin-2', 'participant'),
    changeRole('admin-2', 'admin-1', 'participant'),
  ]);
  assert.equal(results.filter((result) => result.status === 'fulfilled').length, 1);
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    assert.equal((await getDoc(doc(db, 'adminConfig/access'))).data().count, 1);
    assert.equal((await getDocs(query(collection(db, 'users'), where('role', '==', 'admin')))).size, 1);
  });
});

test('blocking and unblocking takes effect on existing sessions and requires an audit record', async () => {
  await seedUser('admin-1', 'admin');
  await seedEvent('block-event');
  const admin = testEnvironment.authenticatedContext('admin-1').firestore();
  const user = testEnvironment.authenticatedContext('p1').firestore();
  const profile = doc(admin, 'users', 'p1');
  await assertFails(updateDoc(profile, { blocked: true }));
  for (const blocked of [true, false]) {
    const batch = writeBatch(admin);
    const log = doc(collection(admin, 'adminAudit'));
    batch.update(profile, { blocked, adminAction: log.id });
    batch.set(log, auditEntry('admin-1', 'p1', 'block',
      blocked ? 'active' : 'blocked', blocked ? 'blocked' : 'active'));
    await assertSucceeds(batch.commit());
    const write = updateDoc(doc(user, 'users', 'p1'), { displayName: 'Nombre nuevo' });
    if (blocked) {
      await assertFails(write);
      await assertFails(transactReservation({ uid: 'p1', eventId: 'block-event', expectedCount: 1 }));
    } else {
      await assertSucceeds(write);
      await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'block-event', expectedCount: 1 }));
    }
  }
});

test('logical deletion hides the event, preserves reservations and cannot be reverted by the organizer', async () => {
  await seedUser('admin-1', 'admin');
  await seedUser('organizer-1', 'organizer');
  await seedEvent('removed');
  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'removed', expectedCount: 1 }));
  const admin = testEnvironment.authenticatedContext('admin-1').firestore();
  const owner = testEnvironment.authenticatedContext('organizer-1').firestore();
  const visitor = testEnvironment.unauthenticatedContext().firestore();
  for (const [from, to] of [['published', 'moderated'], ['moderated', 'deleted']]) {
    const batch = writeBatch(admin);
    const log = doc(collection(admin, 'adminAudit'));
    batch.update(doc(admin, 'events', 'removed'), { status: to, adminAction: log.id });
    batch.set(log, auditEntry('admin-1', 'removed', 'event', from, to));
    await assertSucceeds(batch.commit());
  }
  await assertFails(getDoc(doc(visitor, 'events', 'removed')));
  await assertFails(updateDoc(doc(owner, 'events', 'removed'), { status: 'published' }));
  await assertFails(deleteDoc(doc(admin, 'events', 'removed')));
  assert.equal((await getDocs(collectionGroup(admin, 'reservations'))).size, 1);
  await assertSucceeds(transactReservation({ uid: 'p1', eventId: 'removed', expectedCount: 0, nextStatus: 'cancelled' }));
});
