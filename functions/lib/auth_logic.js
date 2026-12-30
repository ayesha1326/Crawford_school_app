'use strict';

/**
 * Pure Firebase Admin SDK backend handlers for Crawford Grammar School.
 * Designed so all authentication, password-recovery, and provisioning rules
 * execute cleanly under both Cloud Functions and local Node unit tests.
 */

function normalizeUsername(raw) {
  return String(raw || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '')
    .replace(/[^A-Z0-9\-_]/g, '');
}

function normalizeEmail(raw) {
  return String(raw || '').trim().toLowerCase();
}

function extractClassCode(grade) {
  const clean = String(grade || '').trim().toUpperCase();
  if (!clean) return 'GEN';
  const digits = clean.replace(/[^0-9]/g, '');
  if (digits.length > 0) return digits;
  if (clean.includes('NURSERY')) return 'NUR';
  if (clean.includes('PREP')) return 'PREP';
  if (clean.includes('KG')) return 'KG';
  if (clean.includes('PLAY')) return 'PG';
  return clean.replace(/[^A-Z0-9]/g, '').slice(0, 6) || 'GEN';
}

function buildStudentUsername({ grade, rollNumber, section }) {
  const classCode = extractClassCode(grade);
  const cleanRoll = String(rollNumber || '')
    .trim()
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, '');
  const cleanSec = String(section || '')
    .trim()
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, '');
  if (!cleanRoll) {
    throw new Error('Roll number is required to generate student username.');
  }
  if (cleanSec) {
    return normalizeUsername(`CGS-${classCode}${cleanSec}-${cleanRoll}`);
  }
  return normalizeUsername(`CGS-${classCode}-${cleanRoll}`);
}

function maskEmail(email) {
  const clean = normalizeEmail(email);
  const parts = clean.split('@');
  if (parts.length !== 2) return '***';
  const [local, domain] = parts;
  const visible = local.length <= 2 ? local.slice(0, 1) : local.slice(0, 2);
  return `${visible}***@${domain}`;
}

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const _rateBuckets = new Map();

function checkRateLimit(
  key,
  { maxRequests = 20, windowMs = 60 * 1000, nowMs = Date.now() } = {}
) {
  const bucketKey = String(key || 'global');
  const current = _rateBuckets.get(bucketKey);
  if (!current || nowMs - current.windowStart >= windowMs) {
    _rateBuckets.set(bucketKey, { windowStart: nowMs, count: 1 });
    return;
  }
  current.count += 1;
  if (current.count > maxRequests) {
    throw new HttpError(
      429,
      'Too many authentication attempts. Please wait a minute and try again.'
    );
  }
}

async function resolveStudentAccountByUsername({ db, auth, rawUsername }) {
  const username = normalizeUsername(rawUsername);
  if (!username || username.length < 4) {
    return null;
  }

  let uid = '';
  let studentId = '';
  let studentData = null;

  const lookupSnap = await db.collection('student_usernames').doc(username).get();
  if (lookupSnap.exists) {
    const data = lookupSnap.data() || {};
    uid = String(data.uid || '').trim();
    studentId = String(data.studentId || '').trim();
  }

  if (studentId) {
    const stSnap = await db.collection('students').doc(studentId).get();
    if (stSnap.exists) {
      studentData = stSnap.data() || {};
      if (!uid) {
        uid = String(studentData.authUid || studentData.uid || '').trim();
      }
    }
  } else {
    const querySnap = await db
      .collection('students')
      .where('username', '==', username)
      .limit(1)
      .get();
    if (!querySnap.empty) {
      const doc = querySnap.docs[0];
      studentId = doc.id;
      studentData = doc.data() || {};
      uid = String(studentData.authUid || studentData.uid || '').trim();
    }
  }

  if (!uid || !studentData) {
    return null;
  }

  const userSnap = await db.collection('users').doc(uid).get();
  if (!userSnap.exists) {
    return null;
  }
  const userData = userSnap.data() || {};
  if (String(userData.role || '').trim().toLowerCase() !== 'student') {
    return null;
  }

  const userRecord = await auth.getUser(uid);
  const authEmail = normalizeEmail(userRecord.email);
  if (!authEmail) {
    return null;
  }

  const recordActive =
    studentData.isActive !== false &&
    String(studentData.status || 'Active') === 'Active';
  const accountActive = userData.isActive === true && !userRecord.disabled;

  return {
    username,
    uid,
    studentId,
    authEmail,
    isActive: recordActive && accountActive,
    studentData,
    userData,
  };
}

/**
 * Authenticates a student strictly by school username + password.
 * Never trusts any email provided by the client.
 * Returns `{ customToken, uid, username }`.
 */
async function handleStudentLogin(
  body,
  { db, auth, fetchImpl, webApiKey, serverTimestamp }
) {
  const rawUsername = body && typeof body.username === 'string' ? body.username : '';
  const username = normalizeUsername(rawUsername);
  const password = body && typeof body.password === 'string' ? body.password : '';

  if (!username || username.length < 4 || username.length > 40) {
    throw new HttpError(400, 'Please enter a valid student school username.');
  }
  if (!password || password.length > 128) {
    throw new HttpError(400, 'School username and password are required.');
  }

  const resolved = await resolveStudentAccountByUsername({
    db,
    auth,
    rawUsername: username,
  });

  if (!resolved) {
    throw new HttpError(401, 'Invalid school username or password.');
  }

  // Verify the password directly against Firebase Auth using the server-resolved email.
  const verifyResp = await fetchImpl(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(webApiKey)}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: resolved.authEmail,
        password,
        returnSecureToken: false,
      }),
    }
  );

  if (!verifyResp.ok) {
    let idpCode = '';
    try {
      if (typeof verifyResp.json === 'function') {
        const errBody = await verifyResp.json();
        idpCode = String((errBody && errBody.error && errBody.error.message) || '');
      }
    } catch (_) {}
    if (idpCode.includes('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      throw new HttpError(
        429,
        'Too many failed login attempts. Please wait a moment and try again.'
      );
    }
    if (idpCode.includes('USER_DISABLED')) {
      throw new HttpError(
        403,
        'Your student account is currently inactive. Please contact School Administration.'
      );
    }
    throw new HttpError(401, 'Invalid school username or password.');
  }

  // Only reveal inactive status after valid password authentication (prevents enumeration).
  if (!resolved.isActive) {
    throw new HttpError(
      403,
      'Your student account is currently inactive. Please contact School Administration.'
    );
  }

  await auth.setCustomUserClaims(resolved.uid, {
    role: 'student',
    username: resolved.username,
  });

  await db.collection('users').doc(resolved.uid).set(
    {
      username: resolved.username,
      lastLoginAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    },
    { merge: true }
  );

  const customToken = await auth.createCustomToken(resolved.uid, {
    role: 'student',
    username: resolved.username,
  });

  return {
    customToken,
    uid: resolved.uid,
    username: resolved.username,
    role: 'student',
    name: String(resolved.userData.name || resolved.studentData.name || ''),
  };
}

/**
 * Triggers a Firebase password reset email to the student's authoritative real
 * registered email resolved from their school username via Admin SDK.
 * Always responds generically to avoid exposing complete emails or enumerating users.
 */
async function handleStudentPasswordReset(
  body,
  { db, auth, fetchImpl, webApiKey }
) {
  const username = normalizeUsername(body && body.username);
  if (!username || username.length < 4) {
    throw new HttpError(400, 'Please enter a valid student school username.');
  }

  const genericMessage =
    'If an active student account matches that school username, Firebase has sent a password reset link to the registered email address on file.';

  const resolved = await resolveStudentAccountByUsername({
    db,
    auth,
    rawUsername: username,
  });

  if (resolved && resolved.isActive) {
    const resp = await fetchImpl(
      `https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=${encodeURIComponent(webApiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          requestType: 'PASSWORD_RESET',
          email: resolved.authEmail,
        }),
      }
    );
    if (!resp.ok) {
      throw new HttpError(
        502,
        'Unable to dispatch password reset request at this time. Please try again.'
      );
    }
  }

  return {
    ok: true,
    message: genericMessage,
  };
}

async function requireActiveAdmin({ auth, db, authorizationHeader }) {
  const rawHeader = String(authorizationHeader || '');
  const match = rawHeader.match(/^Bearer\s+(.+)$/i);
  if (!match) {
    throw new HttpError(401, 'Missing Admin Authorization Bearer token.');
  }
  const decoded = await auth.verifyIdToken(match[1].trim());
  const adminSnap = await db.collection('users').doc(decoded.uid).get();
  if (!adminSnap.exists) {
    throw new HttpError(403, 'Authorized Admin profile not found.');
  }
  const adminData = adminSnap.data() || {};
  if (
    String(adminData.role || '').trim().toLowerCase() !== 'admin' ||
    adminData.isActive !== true
  ) {
    throw new HttpError(403, 'Only active Administrators may provision school accounts.');
  }
  return { uid: decoded.uid, data: adminData };
}

async function reserveUniqueStudentUsername({ db, grade, rollNumber, section, requestedUsername }) {
  const candidates = [];
  const requested = normalizeUsername(requestedUsername);
  if (requested) candidates.push(requested);
  candidates.push(buildStudentUsername({ grade, rollNumber }));
  if (section) {
    candidates.push(buildStudentUsername({ grade, rollNumber, section }));
  }

  for (const candidate of candidates) {
    if (!candidate) continue;
    const snap = await db.collection('student_usernames').doc(candidate).get();
    if (!snap.exists) {
      return candidate;
    }
  }
  throw new HttpError(
    409,
    `School username for ${grade}-${section || ''} Roll ${rollNumber} is already assigned.`
  );
}

/**
 * Creates a Student Firebase Auth user + Firestore links via Admin SDK
 * without disturbing the calling Admin's session. Never stores plaintext passwords.
 */
async function handleAdminCreateStudentAccount(
  body,
  { db, auth, authorizationHeader, serverTimestamp }
) {
  const adminActor = await requireActiveAdmin({ auth, db, authorizationHeader });

  const studentId = String((body && body.studentId) || '').trim();
  const name = String((body && body.name) || '').trim();
  const realEmail = normalizeEmail(body && body.realEmail);
  const password = String((body && body.password) || '');
  const grade = String((body && body.grade) || '').trim();
  const section = String((body && body.section) || 'A').trim();
  const rollNumber = String((body && body.rollNumber) || '').trim();
  const admissionNumber = String((body && body.admissionNumber) || '').trim().toUpperCase();
  const academicSession = String((body && body.academicSession) || '2026-2027').trim();
  const phone = String((body && body.phone) || '').trim();

  if (!studentId || !name || !realEmail || password.length < 6 || !grade || !rollNumber) {
    throw new HttpError(
      400,
      'studentId, name, grade, rollNumber, realEmail, and password (6+ chars) are required.'
    );
  }

  const username = await reserveUniqueStudentUsername({
    db,
    grade,
    rollNumber,
    section,
    requestedUsername: body && body.username,
  });

  const userRecord = await auth.createUser({
    email: realEmail,
    password,
    displayName: name,
    disabled: false,
  });

  try {
    await auth.setCustomUserClaims(userRecord.uid, {
      role: 'student',
      username,
    });

    const batch = db.batch();
    const userRef = db.collection('users').doc(userRecord.uid);
    const usernameRef = db.collection('student_usernames').doc(username);
    const studentRef = db.collection('students').doc(studentId);
    const auditRef = db.collection('auditLogs').doc();

    batch.set(userRef, {
      uid: userRecord.uid,
      name,
      email: realEmail,
      username,
      phone,
      role: 'student',
      status: 'active',
      isActive: true,
      isSuperAdmin: false,
      linkedRecordId: studentId,
      studentId,
      officialId: admissionNumber || username,
      registrationStatus: 'registered',
      designation: `${grade}-${section} • Roll ${rollNumber}`,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });

    batch.set(usernameRef, {
      username,
      uid: userRecord.uid,
      studentId,
      grade,
      section,
      rollNumber,
      academicSession,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });

    batch.set(
      studentRef,
      {
        uid: userRecord.uid,
        authUid: userRecord.uid,
        username,
        studentEmail: realEmail,
        registrationStatus: 'registered',
        updatedAt: serverTimestamp(),
      },
      { merge: true }
    );

    batch.set(auditRef, {
      action: 'CREATE_STUDENT_ACCOUNT',
      module: 'Students',
      details: `Provisioned Student login ${username} (UID: ${userRecord.uid})`,
      actorUid: adminActor.uid,
      actorName: String(adminActor.data.name || 'Admin'),
      actorRole: 'admin',
      createdAt: serverTimestamp(),
    });

    await batch.commit();
  } catch (err) {
    // Roll back Auth user if Firestore persistence failed so state stays atomic.
    await auth.deleteUser(userRecord.uid).catch(() => {});
    throw err;
  }

  return {
    uid: userRecord.uid,
    username,
    maskedEmail: maskEmail(realEmail),
  };
}

/**
 * Creates a Teacher Firebase Auth user + Firestore links via Admin SDK
 * using the teacher's real registered email address.
 */
async function handleAdminCreateTeacherAccount(
  body,
  { db, auth, authorizationHeader, serverTimestamp }
) {
  const adminActor = await requireActiveAdmin({ auth, db, authorizationHeader });

  const teacherId = String((body && body.teacherId) || '').trim();
  const name = String((body && body.name) || '').trim();
  const employeeId = String((body && body.employeeId) || '').trim().toUpperCase();
  const realEmail = normalizeEmail(body && (body.realEmail || body.email));
  const password = String((body && body.password) || '');
  const phone = String((body && body.phone) || '').trim();
  const designation = String((body && body.designation) || 'Subject Teacher').trim();

  if (!teacherId || !name || !realEmail || password.length < 6) {
    throw new HttpError(
      400,
      'teacherId, name, realEmail, and password (6+ chars) are required.'
    );
  }

  const userRecord = await auth.createUser({
    email: realEmail,
    password,
    displayName: name,
    disabled: false,
  });

  try {
    await auth.setCustomUserClaims(userRecord.uid, {
      role: 'teacher',
    });

    const batch = db.batch();
    const userRef = db.collection('users').doc(userRecord.uid);
    const teacherRef = db.collection('teachers').doc(teacherId);
    const auditRef = db.collection('auditLogs').doc();

    batch.set(userRef, {
      uid: userRecord.uid,
      name,
      email: realEmail,
      phone,
      role: 'teacher',
      status: 'active',
      isActive: true,
      isSuperAdmin: false,
      linkedRecordId: teacherId,
      teacherId,
      officialId: employeeId,
      registrationStatus: 'registered',
      designation,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });

    batch.set(
      teacherRef,
      {
        uid: userRecord.uid,
        authUid: userRecord.uid,
        email: realEmail,
        registrationStatus: 'registered',
        updatedAt: serverTimestamp(),
      },
      { merge: true }
    );

    batch.set(auditRef, {
      action: 'CREATE_TEACHER_ACCOUNT',
      module: 'Teachers',
      details: `Provisioned Teacher login ${realEmail} (UID: ${userRecord.uid})`,
      actorUid: adminActor.uid,
      actorName: String(adminActor.data.name || 'Admin'),
      actorRole: 'admin',
      createdAt: serverTimestamp(),
    });

    await batch.commit();
  } catch (err) {
    await auth.deleteUser(userRecord.uid).catch(() => {});
    throw err;
  }

  return {
    uid: userRecord.uid,
    email: realEmail,
  };
}

/**
 * Creates an active Admin Firebase Auth user + Firestore links (`users` + `admins`)
 * via Admin SDK without disturbing the calling Admin's session.
 */
async function handleAdminCreateAdminAccount(
  body,
  { db, auth, authorizationHeader, serverTimestamp }
) {
  const adminActor = await requireActiveAdmin({ auth, db, authorizationHeader });

  const name = String((body && body.name) || '').trim();
  const realEmail = normalizeEmail(body && (body.realEmail || body.email));
  const password = String((body && body.password) || '');
  const phone = String((body && body.phone) || '').trim();
  const designation =
    String((body && body.designation) || 'School Administrator').trim() ||
    'School Administrator';
  const requestedAdminId = String((body && body.adminId) || '')
    .trim()
    .toUpperCase();

  if (!name || !realEmail || password.length < 6) {
    throw new HttpError(
      400,
      'name, realEmail, and password (6+ chars) are required.'
    );
  }

  const dupUser = await db
    .collection('users')
    .where('email', '==', realEmail)
    .limit(1)
    .get();
  if (!dupUser.empty) {
    throw new HttpError(409, `An account with email "${realEmail}" already exists.`);
  }

  if (requestedAdminId) {
    const dupAdminId = await db
      .collection('admins')
      .where('adminId', '==', requestedAdminId)
      .limit(1)
      .get();
    if (!dupAdminId.empty) {
      throw new HttpError(409, `Admin ID "${requestedAdminId}" already exists.`);
    }
  }

  const userRecord = await auth.createUser({
    email: realEmail,
    password,
    displayName: name,
    disabled: false,
  });

  const resolvedAdminId =
    requestedAdminId || `ADM-${userRecord.uid.slice(0, 6).toUpperCase()}`;

  try {
    await auth.setCustomUserClaims(userRecord.uid, {
      role: 'admin',
    });

    const batch = db.batch();
    const userRef = db.collection('users').doc(userRecord.uid);
    const adminRef = db.collection('admins').doc(userRecord.uid);
    const auditRef = db.collection('auditLogs').doc();

    batch.set(userRef, {
      uid: userRecord.uid,
      name,
      email: realEmail,
      phone,
      role: 'admin',
      status: 'active',
      isActive: true,
      isSuperAdmin: true,
      linkedRecordId: userRecord.uid,
      officialId: resolvedAdminId,
      registrationStatus: 'registered',
      designation,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });

    batch.set(adminRef, {
      uid: userRecord.uid,
      authUid: userRecord.uid,
      adminId: resolvedAdminId,
      employeeId: resolvedAdminId,
      name,
      email: realEmail,
      phone,
      designation,
      role: 'admin',
      isSuperAdmin: true,
      allowRegistration: true,
      status: 'active',
      isActive: true,
      registrationStatus: 'registered',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });

    batch.set(auditRef, {
      action: 'CREATE_ADMIN_ACCOUNT',
      module: 'Administration',
      details: `Provisioned Admin account ${realEmail} [${resolvedAdminId}] (UID: ${userRecord.uid})`,
      actorUid: adminActor.uid,
      actorName: String(adminActor.data.name || 'Admin'),
      actorRole: 'admin',
      createdAt: serverTimestamp(),
    });

    await batch.commit();
  } catch (err) {
    await auth.deleteUser(userRecord.uid).catch(() => {});
    throw err;
  }

  return {
    uid: userRecord.uid,
    adminId: resolvedAdminId,
    email: realEmail,
  };
}

module.exports = {
  HttpError,
  checkRateLimit,
  normalizeUsername,
  normalizeEmail,
  extractClassCode,
  buildStudentUsername,
  maskEmail,
  resolveStudentAccountByUsername,
  handleStudentLogin,
  handleStudentPasswordReset,
  handleAdminCreateStudentAccount,
  handleAdminCreateTeacherAccount,
  handleAdminCreateAdminAccount,
};
