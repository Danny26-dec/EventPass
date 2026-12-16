import { parseArgs } from 'node:util';

const { values } = parseArgs({ args: process.argv.slice(2), options: {
  'owner-uid': { type: 'string' },
  'lead-uid': { type: 'string' },
  apply: { type: 'boolean', default: false },
} });
const ownerUid = values['owner-uid'];
const leadUid = values['lead-uid'];
const project = 'eventpass-238fe';
const database = 'projects/' + project + '/databases/(default)';
const documents = 'https://firestore.googleapis.com/v1/' + database + '/documents';
const token = process.env.EVENTPASS_MIGRATION_TOKEN;
const personalRoles = ['participant', 'organizer'];

if (!ownerUid || !leadUid || ownerUid === leadUid || !token) {
  throw new Error('Se necesitan dos UID verificados y EVENTPASS_MIGRATION_TOKEN.');
}

async function request(url, body) {
  const response = await fetch(url, {
    method: body ? 'POST' : 'GET',
    headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  if (!response.ok) throw new Error('Firebase respondió HTTP ' + response.status);
  return response.json();
}

async function pages(url, list, size) {
  let cursor;
  const result = [];
  const tokenParam = list === 'documents' ? 'pageToken' : 'nextPageToken';
  do {
    const query = new URLSearchParams({ [size]: '100' });
    if (cursor) query.set(tokenParam, cursor);
    const data = await request(url + '?' + query);
    result.push(...(data[list] ?? []));
    cursor = data.nextPageToken;
  } while (cursor);
  return result;
}

const stringField = (doc, field) => doc?.fields?.[field]?.stringValue;
const uidOf = (doc) => doc.name.split('/').at(-1);
const [profiles, guard, accounts] = await Promise.all([
  pages(documents + '/users', 'documents', 'pageSize'),
  request(documents + '/adminConfig/access'),
  pages('https://identitytoolkit.googleapis.com/v1/projects/' + project + '/accounts:batchGet', 'users', 'maxResults'),
]);
const byUid = new Map(accounts.map((account) => [account.localId, account]));
const administrators = profiles.filter((doc) => stringField(doc, 'role') === 'admin');
if (guard.fields.ownerUid || guard.fields.leadUid || profiles.some((doc) => doc.fields?.adminLevel)) {
  throw new Error('La jerarquía ya tiene datos. Revisa el estado antes de continuar.');
}
if (administrators.length < 2 || Number(guard.fields.count.integerValue) !== administrators.length
    || ![ownerUid, leadUid].every((uid) => administrators.some((doc) => uidOf(doc) === uid))) {
  throw new Error('Los UID o el contador no coinciden con las cuentas administrativas actuales.');
}
const writes = administrators.map((profile) => {
  const uid = uidOf(profile);
  const previous = stringField(profile, 'previousRole');
  const account = byUid.get(uid);
  if (!account || account.disabled || profile.fields.blocked?.booleanValue === true
      || account.email?.toLowerCase() !== stringField(profile, 'email')?.toLowerCase()
      || (previous != null && !personalRoles.includes(previous))) {
    throw new Error('Un perfil administrativo no coincide con Authentication o está inactivo.');
  }
  const level = uid === ownerUid ? 'owner' : uid === leadUid ? 'lead' : 'normal';
  return {
    update: { name: profile.name, fields: {
      role: { stringValue: previous ?? 'participant' },
      adminLevel: { stringValue: level },
    } },
    updateMask: { fieldPaths: ['role', 'adminLevel', 'previousRole'] },
    currentDocument: { updateTime: profile.updateTime },
  };
});
writes.push({
  update: { name: guard.name, fields: {
    ownerUid: { stringValue: ownerUid },
    leadUid: { stringValue: leadUid },
    count: { integerValue: String(administrators.length) },
  } },
  updateMask: { fieldPaths: ['ownerUid', 'leadUid', 'count'] },
  currentDocument: { updateTime: guard.updateTime },
});
if (writes.length > 500) throw new Error('La migración excede el límite de una escritura atómica.');
console.log(project + ' · perfiles verificados: ' + profiles.length);
console.log('Administradores que se conservarán: ' + administrators.length);
console.log('Documentos administrativos del plan: ' + writes.length);
if (values.apply) {
  await request(documents + ':commit', { writes });
  console.log('Migración aplicada en una escritura atómica.');
} else {
  console.log('Modo lectura. No se aplicó la migración.');
}
