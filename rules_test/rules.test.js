const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, collection, getDoc, getDocs, setDoc, updateDoc, deleteDoc,
  serverTimestamp, setLogLevel } = require('firebase/firestore');
const { readFileSync } = require('node:fs');
const assert = require('node:assert/strict');

async function denied(name, operation) {
  const error = await assertFails(operation);
  assert.equal(error.code, 'permission-denied');
  console.log('PASS', name, '-', error.code);
}

async function run() {
  setLogLevel('silent');
  const env = await initializeTestEnvironment({
    projectId: 'demo-board-rules',
    firestore: {
      host: '127.0.0.1', port: 8180,
      rules: readFileSync('../firestore.rules', 'utf8'),
    },
  });
  try {
    await env.clearFirestore();
    const maya = env.authenticatedContext('maya').firestore();
    const sam = env.authenticatedContext('sam').firestore();
    const guest = env.unauthenticatedContext().firestore();
    const profile = {uid: 'maya', firstName: 'Maya', lastName: 'Lee',
      role: 'student', registrationDateTime: serverTimestamp()};
    const user = doc(maya, 'users/maya');
    const post = doc(maya, 'messages/draft1');
    const other = doc(sam, 'messages/draft1');
    const message = {authorUid: 'maya', authorName: 'Maya',
      text: 'Study group', createdAt: serverTimestamp()};
    const edit = {text: 'Study group at noon', editedAt: serverTimestamp()};

    await denied('Signed-out board read', getDocs(collection(guest, 'messages')));
    await denied('Role change at signup', setDoc(user, {...profile, role: 'admin'}));
    await assertSucceeds(setDoc(user, profile));
    await assertSucceeds(getDoc(user));
    await denied('Read private profile', getDoc(doc(sam, 'users/maya')));
    await denied('Replace profile', setDoc(user, profile));
    await denied('Forged author UID', setDoc(doc(sam, 'messages/fake'), message));
    await denied('Fake first name', setDoc(post, {...message, authorName: 'Sam'}));
    await denied('Blank post', setDoc(post, {...message, text: '   '}));
    await denied('Extra field', setDoc(post, {...message, admin: true}));
    await assertSucceeds(setDoc(post, message));
    await assertSucceeds(getDoc(other));
    await denied('Repeated create at draft1', setDoc(post, message));
    const board = await getDocs(collection(maya, 'messages'));
    assert.equal(board.size, 1);
    assert.equal(board.docs[0].id, 'draft1');
    console.log('PASS Two creates, one document:', board.docs[0].id);
    await denied('Cross-user edit', updateDoc(other, edit));
    await denied('Cross-user delete', deleteDoc(other));
    await denied('Change author', updateDoc(post, {...edit, authorUid: 'sam'}));
    await denied('Change creation time', updateDoc(post, {...edit, createdAt: serverTimestamp()}));
    await denied('Long edit', updateDoc(post, {...edit, text: 'a'.repeat(501)}));
    await denied('Non-text edit', updateDoc(post, {...edit, text: 12}));
    await assertSucceeds(updateDoc(post, edit));
    assert.equal((await getDoc(post)).data().text, edit.text);
    await assertSucceeds(deleteDoc(post));
    assert.equal((await getDoc(post)).exists(), false);
    console.log('PASS Owner create, read, edit and delete');
  } finally {
    await env.cleanup();
  }
}

run().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
