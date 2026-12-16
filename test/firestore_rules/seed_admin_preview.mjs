import { randomBytes } from 'node:crypto';

// Datos desechables para la revisión manual del panel. Solo loopback.
const project = 'demo-eventpass';
const root = 'http://127.0.0.1:8080/v1/projects/' + project + '/databases/(default)/documents/';
const password = randomBytes(18).toString('base64url');
const accounts = [
  ['admin', 'admin', 'Administrador de revisión'],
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
for (const [name, role, displayName] of accounts) {
  const email = name + '@eventpass.test';
  const user = await request('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-api-key', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  ids[role] = user.localId;
  await document('users/' + user.localId, {
    email, role, displayName, ...(role === 'admin' ? { previousRole: 'participant' } : {}),
  });
}
await document('adminConfig/access', { count: 1 });
await document('events/revision-local', {
  title: 'Encuentro de revisión local', category: 'Música', venue: 'La Paz',
  description: 'Evento desechable en Firebase Emulator Suite.', status: 'published',
  startsAt: '2027-12-15T19:00:00.000', organizerId: ids.organizer,
  capacity: 10, reservedCount: 1,
});
await document('events/revision-local/reservations/' + ids.participant, {
  userId: ids.participant, eventId: 'revision-local', status: 'reserved',
});
console.log('Datos preparados en demo-eventpass en localhost. Cuenta administrativa: admin@eventpass.test');

console.log('Contraseña temporal para los emuladores locales:', password);
