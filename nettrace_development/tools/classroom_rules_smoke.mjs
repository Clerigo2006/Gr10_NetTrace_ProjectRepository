import assert from 'node:assert/strict';
import {randomBytes, randomUUID} from 'node:crypto';

const authHost = emulatorHost(process.env.FIREBASE_AUTH_EMULATOR_HOST, '127.0.0.1:9099');
const dbHost = emulatorHost(process.env.FIRESTORE_EMULATOR_HOST, '127.0.0.1:8080');
const authURL = 'http://' + authHost + '/identitytoolkit.googleapis.com/v1/accounts:signUp?key=test';
const root = 'projects/demo-nettrace-classrooms/databases/(default)/documents';
const endpoint = 'http://' + dbHost + '/v1/' + root;
const code = randomBytes(6).toString('hex').toUpperCase();
const room = 'classrooms/' + code;
const task = room + '/tasks/test';
const key = room + '/answerKeys/test';
const checked = [];

function emulatorHost(value, fallback) {
  const host = value ?? fallback;
  assert.match(host, /^(localhost|127\.0\.0\.1):\d+$/);
  return host;
}

async function request(url, {token, body, method = body ? 'POST' : 'GET'} = {}) {
  const response = await fetch(url, {
    method,
    headers: {'Content-Type': 'application/json', ...(token && {Authorization: 'Bearer ' + token})},
    body: body ? JSON.stringify(body) : undefined,
    signal: AbortSignal.timeout(8000),
  });
  return {status: response.status, body: await response.json()};
}

async function account() {
  const {status, body} = await request(authURL, {body: {email: randomUUID() + '@example.test', password: 'local-emulator-test-only', returnSecureToken: true}});
  assert.equal(status, 200, JSON.stringify(body));
  return {uid: body.localId, token: body.idToken};
}

function encode(value) {
  if (typeof value === 'number') return {integerValue: String(value)};
  if (typeof value === 'string') return {stringValue: value};
  if (typeof value === 'boolean') return {booleanValue: value};
  if (Array.isArray(value)) return {arrayValue: {values: value.map(encode)}};
  return {mapValue: {fields: encodeFields(value)}};
}
const encodeFields = data => Object.fromEntries(Object.entries(data).map(([field, value]) => [field, encode(value)]));
const update = (path, data, times = [], mask) => ({
  update: {name: root + '/' + path, fields: encodeFields(data)},
  ...(times.length ? {updateTransforms: times.map(fieldPath => ({fieldPath, setToServerValue: 'REQUEST_TIME'}))} : {}),
  ...(mask ? {updateMask: {fieldPaths: mask}} : {}),
});
const settings = (user, kind) => 'classroomAccounts/' + user.uid + '/settings/' + kind;
const attempt = user => task + '/attempts/' + user.uid;
const commit = (user, ...writes) => request(endpoint + ':commit', {token: user?.token, body: {writes}});
const get = (user, path) => request(endpoint + '/' + path, {token: user?.token});
async function check(label, expected, promise) {
  const response = await promise;
  assert.equal(response.status, expected, label + ' ' + JSON.stringify(response.body));
  checked.push(label);

  return response.body;
}
const [owner, student, other] = await Promise.all([account(), account(), account()]);
const questions = [{prompt: 'Which device connects networks?', options: ['Printer', 'Router', 'Monitor', 'Keyboard']}];
const details = {title: 'Port check', instructions: 'Use the diagram.', questions};
await check('anonymous access rejected', 403, get(null, room));
await check('instructor can create class', 200, commit(owner, update(room, {name: 'Networking 1', ownerId: owner.uid}), update(settings(owner, 'owned'), {code})));
await check('instructor can publish with private key', 200, commit(owner, update(task, details, ['publishedAt']), update(key, {answers: [1]})));
await check('outsider cannot read the task', 403, get(other, task));
await check('matching authenticated classroom code grants membership', 200, commit(student, update(room + '/members/' + student.uid, {joined: true}), update(settings(student, 'joined'), {code})));
await check('returning student can join again', 200, commit(student, update(room + '/members/' + student.uid, {joined: true}), update(settings(student, 'joined'), {code})));
await check('student can read the question', 200, get(student, task));
await check('student cannot read the answer key', 403, get(student, key));
await check('student cannot publish in owner classroom', 403, commit(student, update(room + '/tasks/second', details, ['publishedAt']), update(room + '/answerKeys/second', {answers: [0]})));
await check('student cannot submit before accepting', 403, commit(student, update(attempt(student), {answers:[1]}, ['submittedAt'], ['answers'])));
await check('student can accept their task', 200, commit(student, update(attempt(student), {nickname:'Student'}, ['acceptedAt'])));
await check('student cannot store a score', 403, commit(student, update(attempt(student), {score:1,answers:[1]}, ['submittedAt'], ['score','answers'])));
await check('student cannot submit an invalid answer', 403, commit(student, update(attempt(student), {answers:[5]}, ['submittedAt'], ['answers'])));
await check('student can submit once', 200, commit(student, update(attempt(student), {answers:[1]}, ['submittedAt'], ['answers'])));
await check('submitted answer is immutable', 403, commit(student, update(attempt(student), {answers:[2]}, ['submittedAt'], ['answers'])));
await check('another student can join', 200, commit(other, update(room + '/members/' + other.uid, {joined: true}), update(settings(other, 'joined'), {code})));
await check('other student cannot read this submission', 403, get(other, attempt(student)));
await check('class owner can list submissions', 200, get(owner, task + '/attempts'));
const submission = await check('owner reads submitted answer', 200, get(owner, attempt(student)));
const answer = await check('owner reads answer key', 200, get(owner, key));
assert.equal(submission.fields.answers.arrayValue.values[0].integerValue, answer.fields.answers.arrayValue.values[0].integerValue);
console.log(checked.length + ' checks passed.');
checked.forEach(label => console.log('PASS ' + label));
