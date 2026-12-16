import { randomBytes } from 'node:crypto';

// Datos desechables para la revisión manual del panel. Solo loopback.
const project = 'demo-eventpass';
const authPort = Number(process.env.EVENTPASS_AUTH_PORT ?? 9099);
const firestorePort = Number(process.env.EVENTPASS_FIRESTORE_PORT ?? 8080);
const root = 'http://127.0.0.1:' + firestorePort + '/v1/projects/' + project + '/databases/(default)/documents/';
const password = randomBytes(18).toString('base64url');
const accounts = [
  ['admin', 'participant', 'Propietaria de revisión', 'owner'],
  ['principal', 'participant', 'Administradora principal de revisión', 'lead'],
  ['moderador', 'participant', 'Administrador normal de revisión', 'normal'],
  ['organizador', 'organizer', 'Organizador de revisión'],
  ['participante', 'participant', 'Participante de revisión'],
];

async function request(url, options) {
  const response = await fetch(url, options);
  const result = await response.json();
  if (!response.ok) throw new Error(result.error?.message ?? String(response.status));
  return result;
}

async function document(path, data) {
  const fields = Object.fromEntries(Object.entries(data).map(([key, value]) => [
    key, typeof value === 'number' ? { integerValue: String(value) } : { stringValue: value },
  ]));
  await request(root + path, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer owner' },
    body: JSON.stringify({ fields }),
  });
}

const ids = {};
for (const [name, role, displayName, adminLevel] of accounts) {
  const email = name + '@eventpass.test';
  const user = await request('http://127.0.0.1:' + authPort + '/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-api-key', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  ids[adminLevel ?? role] = user.localId;
  await document('users/' + user.localId, {
    email, role, displayName, ...(adminLevel ? { adminLevel } : {}),
  });
}
await document('adminConfig/access', { count: 3, ownerUid: ids.owner, leadUid: ids.lead });
await document('events/revision-local', {
  title: 'Encuentro de revisión local', category: 'Música', venue: 'La Paz',
  description: 'Evento desechable en Firebase Emulator Suite.', status: 'published',
  startsAt: '2027-12-15T19:00:00.000', organizerId: ids.organizer,
  capacity: 10, reservedCount: 1,
});
await document('events/revision-local/reservations/' + ids.participant, {
  userId: ids.participant, eventId: 'revision-local', status: 'reserved',
});
console.log('Datos preparados en demo-eventpass en localhost. Cuentas: admin@eventpass.test, principal@eventpass.test, moderador@eventpass.test, organizador@eventpass.test, participante@eventpass.test');

console.log('Contraseña temporal para los emuladores locales:', password);
