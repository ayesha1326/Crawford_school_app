/**
 * ARCHIVED / NOT DEPLOYED:
 * Student login and forgot password have been switched to direct Firebase Auth
 * Email + Password in Flutter, and Admin account provisioning uses an isolated
 * secondary FirebaseApp instance (CrawfordAccountProvisioner) so Admin stays
 * logged in without deploying Cloud Functions or upgrading to Blaze.
 * Do NOT deploy these obsolete functions unless explicitly approved.
 */
'use strict';

const admin = require('firebase-admin');
const { onRequest } = require('firebase-functions/v2/https');
const cors = require('cors')({ origin: true });
const {
  HttpError,
  checkRateLimit,
  handleStudentLogin,
  handleStudentPasswordReset,
  handleAdminCreateStudentAccount,
  handleAdminCreateTeacherAccount,
  handleAdminCreateAdminAccount,
} = require('./lib/auth_logic');

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();
const auth = admin.auth();
const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();

// Reads the Firebase Web API Key from environment configuration (see functions/.env.example).
// Never hardcode credentials in source control.
function getWebApiKey() {
  const key = String(process.env.FIREBASE_WEB_API_KEY || '').trim();
  if (!key) {
    throw new HttpError(
      500,
      'FIREBASE_WEB_API_KEY is not configured. See functions/.env.example.'
    );
  }
  return key;
}

function getClientKey(req) {
  const fwd = String((req.headers && req.headers['x-forwarded-for']) || '')
    .split(',')[0]
    .trim();
  return fwd || req.ip || 'unknown';
}

function wrapEndpoint(handler, options = {}) {
  const { rateLimitKey = '', maxRequests = 30, windowMs = 60 * 1000 } = options;
  return onRequest(
    {
      region: 'us-central1',
      maxInstances: 10,
      timeoutSeconds: 30,
    },
    (req, res) => {
      cors(req, res, async () => {
        if (req.method === 'OPTIONS') {
          res.status(204).send('');
          return;
        }
        if (req.method !== 'POST') {
          res.status(405).json({ error: 'Method Not Allowed. Use POST.' });
          return;
        }
        try {
          if (rateLimitKey) {
            checkRateLimit(`${rateLimitKey}:${getClientKey(req)}`, {
              maxRequests,
              windowMs,
            });
          }
          const result = await handler(req);
          res.status(200).json(result);
        } catch (err) {
          const status = err instanceof HttpError ? err.status : 500;
          const message =
            err instanceof HttpError
              ? err.message
              : 'Authentication backend error occurred.';
          res.status(status).json({ error: message });
        }
      });
    }
  );
}

exports.studentLogin = wrapEndpoint(
  (req) =>
    handleStudentLogin(req.body || {}, {
      db,
      auth,
      fetchImpl: fetch,
      webApiKey: getWebApiKey(),
      serverTimestamp,
    }),
  { rateLimitKey: 'studentLogin', maxRequests: 20, windowMs: 60 * 1000 }
);

exports.studentPasswordReset = wrapEndpoint(
  (req) =>
    handleStudentPasswordReset(req.body || {}, {
      db,
      auth,
      fetchImpl: fetch,
      webApiKey: getWebApiKey(),
    }),
  { rateLimitKey: 'studentReset', maxRequests: 10, windowMs: 60 * 1000 }
);

exports.adminCreateStudentAccount = wrapEndpoint((req) =>
  handleAdminCreateStudentAccount(req.body || {}, {
    db,
    auth,
    authorizationHeader: req.headers.authorization,
    serverTimestamp,
  })
);

exports.adminCreateTeacherAccount = wrapEndpoint((req) =>
  handleAdminCreateTeacherAccount(req.body || {}, {
    db,
    auth,
    authorizationHeader: req.headers.authorization,
    serverTimestamp,
  })
);

exports.adminCreateAdminAccount = wrapEndpoint((req) =>
  handleAdminCreateAdminAccount(req.body || {}, {
    db,
    auth,
    authorizationHeader: req.headers.authorization,
    serverTimestamp,
  })
);
