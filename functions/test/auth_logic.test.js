'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const {
  HttpError,
  checkRateLimit,
  normalizeUsername,
  buildStudentUsername,
  maskEmail,
  handleStudentLogin,
  handleStudentPasswordReset,
  handleAdminCreateStudentAccount,
  handleAdminCreateTeacherAccount,
  handleAdminCreateAdminAccount,
} = require('../lib/auth_logic');

function createInMemoryEnv(seed = {}) {
  const collections = {
    users: new Map(Object.entries(seed.users || {})),
    students: new Map(Object.entries(seed.students || {})),
    student_usernames: new Map(Object.entries(seed.student_usernames || {})),
    teachers: new Map(Object.entries(seed.teachers || {})),
    auditLogs: new Map(),
  };

  const authUsers = new Map(Object.entries(seed.authUsers || {}));
  let customTokenCount = 0;

  const db = {
    collection(colName) {
      if (!collections[colName]) collections[colName] = new Map();
      const map = collections[colName];
      return {
        doc(id) {
          const docId = id || `auto_${map.size + 1}`;
          return {
            id: docId,
            async get() {
              const val = map.get(docId);
              return {
                id: docId,
                exists: Boolean(val),
                data: () => (val ? { ...val } : undefined),
              };
            },
            async set(data, opts) {
              if (opts && opts.merge && map.has(docId)) {
                map.set(docId, { ...map.get(docId), ...data });
              } else {
                map.set(docId, { ...data });
              }
            },
          };
        },
        where(field, _op, value) {
          return {
            limit(n) {
              return {
                async get() {
                  const docs = [];
                  for (const [id, data] of map.entries()) {
                    if (data[field] === value) {
                      docs.push({ id, data: () => ({ ...data }) });
                      if (docs.length >= n) break;
                    }
                  }
                  return { empty: docs.length === 0, docs };
                },
              };
            },
          };
        },
      };
    },
    batch() {
      const ops = [];
      return {
        set(ref, data, opts) {
          ops.push(() => ref.set(data, opts));
        },
        async commit() {
          for (const op of ops) await op();
        },
      };
    },
  };

  const auth = {
    async verifyIdToken(token) {
      if (token === 'admin-token') return { uid: 'admin_1' };
      if (token === 'student-token') return { uid: 'stu_uid_1' };
      throw new HttpError(401, 'Invalid token');
    },
    async getUser(uid) {
      const u = authUsers.get(uid);
      if (!u) throw new Error('User not found');
      return { ...u };
    },
    async createUser({ email, password, displayName, disabled }) {
      for (const u of authUsers.values()) {
        if (u.email === email) {
          throw new HttpError(409, 'Email already exists');
        }
      }
      const uid = `uid_${authUsers.size + 1}`;
      authUsers.set(uid, {
        uid,
        email,
        password,
        displayName,
        disabled: Boolean(disabled),
        customClaims: {},
      });
      return { uid, email, displayName };
    },
    async deleteUser(uid) {
      authUsers.delete(uid);
    },
    async setCustomUserClaims(uid, claims) {
      const u = authUsers.get(uid);
      if (u) u.customClaims = { ...claims };
    },
    async createCustomToken(uid, claims) {
      customTokenCount += 1;
      return `custom-token:${uid}:${claims.username}:${customTokenCount}`;
    },
  };

  return { db, auth, authUsers, collections };
}

test('username normalization and generation produces CGS-5-12', () => {
  assert.equal(normalizeUsername(' cgs-5-12 '), 'CGS-5-12');
  assert.equal(
    buildStudentUsername({ grade: 'Grade 5', rollNumber: '12' }),
    'CGS-5-12'
  );
  assert.equal(
    buildStudentUsername({ grade: 'Grade 5', rollNumber: '12', section: 'B' }),
    'CGS-5B-12'
  );
  assert.equal(maskEmail('amina.tariq@gmail.com'), 'am***@gmail.com');
});

test('adminCreateStudentAccount enforces Admin Auth and provisions unique CGS-5-12 username without storing password', async () => {
  const { db, auth, collections, authUsers } = createInMemoryEnv({
    users: {
      admin_1: { uid: 'admin_1', name: 'Principal Admin', role: 'admin', isActive: true },
      stu_uid_1: { uid: 'stu_uid_1', name: 'Other', role: 'student', isActive: true },
    },
    students: {
      stu_doc_1: {
        name: 'Amina Tariq',
        grade: 'Grade 5',
        section: 'A',
        rollNumber: '12',
        admissionNumber: 'ADM-501',
        status: 'Active',
        isActive: true,
      },
    },
  });

  await assert.rejects(
    () =>
      handleAdminCreateStudentAccount(
        {
          studentId: 'stu_doc_1',
          name: 'Amina Tariq',
          grade: 'Grade 5',
          section: 'A',
          rollNumber: '12',
          realEmail: 'amina.real@gmail.com',
          password: 'TempPassword!9',
        },
        {
          db,
          auth,
          authorizationHeader: 'Bearer student-token',
          serverTimestamp: () => 'SERVER_TS',
        }
      ),
    (err) => err.status === 403
  );

  const created = await handleAdminCreateStudentAccount(
    {
      studentId: 'stu_doc_1',
      name: 'Amina Tariq',
      grade: 'Grade 5',
      section: 'A',
      rollNumber: '12',
      admissionNumber: 'ADM-501',
      realEmail: 'amina.real@gmail.com',
      password: 'TempPassword!9',
    },
    {
      db,
      auth,
      authorizationHeader: 'Bearer admin-token',
      serverTimestamp: () => 'SERVER_TS',
    }
  );

  assert.equal(created.username, 'CGS-5-12');
  assert.ok(created.uid);
  const storedUser = collections.users.get(created.uid);
  const storedStudent = collections.students.get('stu_doc_1');
  assert.equal(storedUser.username, 'CGS-5-12');
  assert.equal(storedUser.email, 'amina.real@gmail.com');
  assert.equal('password' in storedUser, false);
  assert.equal('password' in storedStudent, false);
  assert.equal(storedStudent.username, 'CGS-5-12');
  assert.equal(authUsers.get(created.uid).password, 'TempPassword!9');
});

test('studentLogin authenticates via server-resolved email + ignores client email spoofing + rejects wrong password', async () => {
  const { db, auth } = createInMemoryEnv({
    users: {
      uid_stu_1: {
        uid: 'uid_stu_1',
        name: 'Amina Tariq',
        email: 'amina.real@gmail.com',
        username: 'CGS-5-12',
        role: 'student',
        isActive: true,
      },
    },
    students: {
      stu_1: {
        uid: 'uid_stu_1',
        authUid: 'uid_stu_1',
        username: 'CGS-5-12',
        studentEmail: 'amina.real@gmail.com',
        status: 'Active',
        isActive: true,
      },
    },
    student_usernames: {
      'CGS-5-12': {
        username: 'CGS-5-12',
        uid: 'uid_stu_1',
        studentId: 'stu_1',
      },
    },
    authUsers: {
      uid_stu_1: {
        uid: 'uid_stu_1',
        email: 'amina.real@gmail.com',
        password: 'NewPassword#2026',
        disabled: false,
      },
    },
  });

  const seenEmails = [];
  const fakeFetch = async (_url, opts) => {
    const payload = JSON.parse(opts.body);
    seenEmails.push(payload.email);
    const valid =
      payload.email === 'amina.real@gmail.com' &&
      payload.password === 'NewPassword#2026';
    return { ok: valid };
  };

  // Client tries to spoof a different email field; backend ignores it completely.
  const loginRes = await handleStudentLogin(
    {
      username: ' cgs-5-12 ',
      email: 'attacker@evil.com',
      password: 'NewPassword#2026',
    },
    {
      db,
      auth,
      fetchImpl: fakeFetch,
      webApiKey: 'test-key',
      serverTimestamp: () => 'SERVER_TS',
    }
  );
  assert.equal(seenEmails[0], 'amina.real@gmail.com');
  assert.equal(loginRes.username, 'CGS-5-12');
  assert.ok(loginRes.customToken.startsWith('custom-token:uid_stu_1:CGS-5-12'));

  await assert.rejects(
    () =>
      handleStudentLogin(
        { username: 'CGS-5-12', password: 'WrongPassword' },
        {
          db,
          auth,
          fetchImpl: fakeFetch,
          webApiKey: 'test-key',
          serverTimestamp: () => 'SERVER_TS',
        }
      ),
    (err) => err.status === 401
  );

  await assert.rejects(
    () =>
      handleStudentLogin(
        { username: 'CGS-99-999', password: 'AnyPassword' },
        {
          db,
          auth,
          fetchImpl: fakeFetch,
          webApiKey: 'test-key',
          serverTimestamp: () => 'SERVER_TS',
        }
      ),
    (err) => err.status === 401
  );
});

test('studentPasswordReset resolves real email server-side, requests OOB reset email, and prevents enumeration', async () => {
  const { db, auth } = createInMemoryEnv({
    users: {
      uid_stu_1: {
        uid: 'uid_stu_1',
        name: 'Amina Tariq',
        email: 'amina.real@gmail.com',
        username: 'CGS-5-12',
        role: 'student',
        isActive: true,
      },
    },
    students: {
      stu_1: {
        uid: 'uid_stu_1',
        authUid: 'uid_stu_1',
        username: 'CGS-5-12',
        studentEmail: 'amina.real@gmail.com',
        status: 'Active',
        isActive: true,
      },
    },
    student_usernames: {
      'CGS-5-12': {
        username: 'CGS-5-12',
        uid: 'uid_stu_1',
        studentId: 'stu_1',
      },
    },
    authUsers: {
      uid_stu_1: {
        uid: 'uid_stu_1',
        email: 'amina.real@gmail.com',
        disabled: false,
      },
    },
  });

  const oobCalls = [];
  const fakeFetch = async (_url, opts) => {
    oobCalls.push(JSON.parse(opts.body));
    return { ok: true };
  };

  const validRes = await handleStudentPasswordReset(
    { username: 'cgs-5-12' },
    { db, auth, fetchImpl: fakeFetch, webApiKey: 'test-key' }
  );
  const unknownRes = await handleStudentPasswordReset(
    { username: 'CGS-99-999' },
    { db, auth, fetchImpl: fakeFetch, webApiKey: 'test-key' }
  );

  assert.equal(oobCalls.length, 1);
  assert.equal(oobCalls[0].requestType, 'PASSWORD_RESET');
  assert.equal(oobCalls[0].email, 'amina.real@gmail.com');
  assert.equal(validRes.message, unknownRes.message);
  assert.equal(validRes.message.includes('amina.real@gmail.com'), false);
});

test('adminCreateTeacherAccount creates Teacher Auth user with real email without storing password', async () => {
  const { db, auth, collections, authUsers } = createInMemoryEnv({
    users: {
      admin_1: { uid: 'admin_1', name: 'Principal Admin', role: 'admin', isActive: true },
    },
    teachers: {
      tch_1: {
        employeeId: 'TCH-01',
        name: 'Sara Khan',
        email: 'sara.khan@gmail.com',
      },
    },
  });

  const res = await handleAdminCreateTeacherAccount(
    {
      teacherId: 'tch_1',
      employeeId: 'TCH-01',
      name: 'Sara Khan',
      realEmail: 'sara.khan@gmail.com',
      password: 'TeacherTemp!1',
    },
    {
      db,
      auth,
      authorizationHeader: 'Bearer admin-token',
      serverTimestamp: () => 'SERVER_TS',
    }
  );

  assert.equal(res.email, 'sara.khan@gmail.com');
  assert.equal(authUsers.get(res.uid).email, 'sara.khan@gmail.com');
  assert.equal('password' in collections.users.get(res.uid), false);
});

test('adminCreateAdminAccount enforces Admin auth, rejects duplicates, and provisions active Admin without password in Firestore', async () => {
  const { db, auth, collections, authUsers } = createInMemoryEnv({
    users: {
      admin_1: {
        uid: 'admin_1',
        name: 'Existing Admin',
        email: 'existing.admin@crawford.edu.pk',
        role: 'admin',
        isActive: true,
      },
      stu_uid_1: { uid: 'stu_uid_1', name: 'Student', role: 'student', isActive: true },
    },
    admins: {},
  });

  await assert.rejects(
    () =>
      handleAdminCreateAdminAccount(
        {
          name: 'Blocked Caller',
          realEmail: 'new.admin@crawford.edu.pk',
          password: 'AdminPassword!1',
          phone: '+923001112233',
        },
        {
          db,
          auth,
          authorizationHeader: 'Bearer student-token',
          serverTimestamp: () => 'SERVER_TS',
        }
      ),
    (err) => err.status === 403
  );

  await assert.rejects(
    () =>
      handleAdminCreateAdminAccount(
        {
          name: 'Duplicate Email Admin',
          realEmail: 'existing.admin@crawford.edu.pk',
          password: 'AdminPassword!1',
          phone: '+923001112233',
        },
        {
          db,
          auth,
          authorizationHeader: 'Bearer admin-token',
          serverTimestamp: () => 'SERVER_TS',
        }
      ),
    (err) => err.status === 409
  );

  const created = await handleAdminCreateAdminAccount(
    {
      name: 'Ayesha Admin',
      realEmail: 'ayesha.admin@crawford.edu.pk',
      password: 'AdminPassword!1',
      phone: '+923001112233',
    },
    {
      db,
      auth,
      authorizationHeader: 'Bearer admin-token',
      serverTimestamp: () => 'SERVER_TS',
    }
  );

  assert.ok(created.uid);
  assert.ok(created.adminId.startsWith('ADM-'));
  const userDoc = collections.users.get(created.uid);
  const adminDoc = collections.admins.get(created.uid);
  assert.equal(userDoc.role, 'admin');
  assert.equal(userDoc.status, 'active');
  assert.equal(userDoc.isActive, true);
  assert.equal(userDoc.uid, created.uid);
  assert.equal('password' in userDoc, false);
  assert.equal(adminDoc.uid, created.uid);
  assert.equal(adminDoc.role, 'admin');
  assert.equal(authUsers.get(created.uid).customClaims.role, 'admin');
});

test('studentLogin blocks inactive student accounts after valid password and enforces rate limiting', async () => {
  const { db, auth } = createInMemoryEnv({
    users: {
      uid_inactive: {
        uid: 'uid_inactive',
        name: 'Inactive Student',
        email: 'inactive.stu@gmail.com',
        username: 'CGS-6-22',
        role: 'student',
        isActive: false,
      },
    },
    students: {
      stu_inactive: {
        uid: 'uid_inactive',
        authUid: 'uid_inactive',
        username: 'CGS-6-22',
        studentEmail: 'inactive.stu@gmail.com',
        status: 'Inactive',
        isActive: false,
      },
    },
    student_usernames: {
      'CGS-6-22': {
        username: 'CGS-6-22',
        uid: 'uid_inactive',
        studentId: 'stu_inactive',
      },
    },
    authUsers: {
      uid_inactive: {
        uid: 'uid_inactive',
        email: 'inactive.stu@gmail.com',
        password: 'ValidPassword1!',
        disabled: false,
      },
    },
  });

  const fakeFetch = async (_url, opts) => {
    const payload = JSON.parse(opts.body);
    return {
      ok:
        payload.email === 'inactive.stu@gmail.com' &&
        payload.password === 'ValidPassword1!',
    };
  };

  await assert.rejects(
    () =>
      handleStudentLogin(
        { username: 'CGS-6-22', password: 'ValidPassword1!' },
        {
          db,
          auth,
          fetchImpl: fakeFetch,
          webApiKey: 'test-key',
          serverTimestamp: () => 'SERVER_TS',
        }
      ),
    (err) => err.status === 403
  );

  checkRateLimit('test-ip', { maxRequests: 2, windowMs: 60000, nowMs: 1000 });
  checkRateLimit('test-ip', { maxRequests: 2, windowMs: 60000, nowMs: 1500 });
  assert.throws(
    () =>
      checkRateLimit('test-ip', { maxRequests: 2, windowMs: 60000, nowMs: 2000 }),
    (err) => err.status === 429
  );
});
