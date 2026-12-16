const fs = require('fs');
const http = require('http');
const path = require('path');
const admin = require('firebase-admin');

function resolveProjectId() {
  const fromEnv =
    process.env.GCLOUD_PROJECT || process.env.FIREBASE_PROJECT_ID;
  if (fromEnv && fromEnv.trim()) return fromEnv.trim();

  try {
    const firebasercPath = path.join(__dirname, '..', '.firebaserc');
    const parsed = JSON.parse(fs.readFileSync(firebasercPath, 'utf8'));
    if (parsed?.projects?.default) return parsed.projects.default;
  } catch (_) {
    // Fall back to known projectId below.
  }
  return 'vietdukyproject';
}

function initFirebaseAdmin() {
  if (admin.apps.length > 0) return admin.app();

  const projectId = resolveProjectId();
  const keyCandidates = [
    process.env.GOOGLE_APPLICATION_CREDENTIALS,
    path.join(__dirname, 'service-account.json'),
    path.join(__dirname, '..', 'service-account.json'),
  ].filter(Boolean);

  for (const keyPath of keyCandidates) {
    if (fs.existsSync(keyPath)) {
      const serviceAccount = JSON.parse(fs.readFileSync(keyPath, 'utf8'));
      return admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
        projectId: serviceAccount.project_id || projectId,
      });
    }
  }

  return admin.initializeApp({ projectId });
}

function normalizeEmail(email) {
  return typeof email === 'string' ? email.trim().toLowerCase() : '';
}

function normalizePhone(phone) {
  return typeof phone === 'string'
    ? phone.replace(/[\s\-()]/g, '').trim()
    : '';
}

function hasPasswordProvider(authUser) {
  return Array.isArray(authUser?.providerData)
    ? authUser.providerData.some((item) => item.providerId === 'password')
    : false;
}

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

async function findEligibleAccount({ email, auth, firestore }) {
  const normalizedEmail = normalizeEmail(email);
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(normalizedEmail)) {
    throw new HttpError(400, 'Vui lòng nhập email hợp lệ.');
  }

  let authUser;
  try {
    authUser = await auth.getUserByEmail(normalizedEmail);
  } catch (error) {
    if (error?.code === 'auth/user-not-found') {
      throw new HttpError(404, 'Email này chưa được đăng ký tài khoản.');
    }
    throw error;
  }

  if (authUser.disabled) {
    throw new HttpError(403, 'Tài khoản này đang bị vô hiệu hóa.');
  }

  if (!hasPasswordProvider(authUser)) {
    throw new HttpError(
      400,
      'Tài khoản này đăng nhập bằng Google và chưa có mật khẩu riêng.',
    );
  }

  const profileSnap = await firestore.collection('users').doc(authUser.uid).get();
  const profile = profileSnap.exists ? profileSnap.data() : null;
  if (!profile) {
    throw new HttpError(404, 'Không tìm thấy hồ sơ người dùng trên hệ thống.');
  }
  if (String(profile.status || 'ACTIVE').toUpperCase() !== 'ACTIVE') {
    throw new HttpError(403, 'Tài khoản này đang bị khóa.');
  }

  const registeredPhone = normalizePhone(profile.phone);
  if (!registeredPhone) {
    throw new HttpError(
      400,
      'Tài khoản chưa có số điện thoại đăng ký để đối chiếu.',
    );
  }
  if (registeredPhone.length < 6) {
    throw new HttpError(
      400,
      'Số điện thoại đăng ký phải có ít nhất 6 ký tự để đặt làm mật khẩu.',
    );
  }

  return {
    uid: authUser.uid,
    email: normalizedEmail,
    registeredPhone,
  };
}

async function handleResetByPhone({ email, phone, auth, firestore }) {
  const normalizedInputPhone = normalizePhone(phone);
  if (!normalizedInputPhone) {
    throw new HttpError(400, 'Vui lòng nhập số điện thoại đã đăng ký.');
  }

  const account = await findEligibleAccount({ email, auth, firestore });
  if (normalizedInputPhone !== account.registeredPhone) {
    throw new HttpError(
      400,
      'Số điện thoại không khớp với số đã đăng ký cho email này.',
    );
  }

  await firestore.collection('users').doc(account.uid).update({
    phoneNormalized: account.registeredPhone,
  });
  await auth.updateUser(account.uid, {
    password: account.registeredPhone,
  });

  return { success: true };
}

async function handlePhoneLogin({
  phone,
  password,
  auth,
  firestore,
  apiKey,
  fetchImpl = fetch,
}) {
  const normalizedPhone = normalizePhone(phone);
  if (normalizedPhone.length < 6) {
    throw new HttpError(400, 'Vui lòng nhập số điện thoại hợp lệ.');
  }
  if (typeof password !== 'string' || password.length === 0) {
    throw new HttpError(400, 'Vui lòng nhập mật khẩu.');
  }

  const snapshot = await firestore
    .collection('users')
    .where('phoneNormalized', '==', normalizedPhone)
    .limit(2)
    .get();
  const matches = snapshot.docs.filter((doc) => {
    const data = doc.data();
    return String(data.status || 'ACTIVE').toUpperCase() === 'ACTIVE'
      && typeof data.email === 'string'
      && data.email.trim()
      && normalizePhone(data.phone) === normalizedPhone;
  });

  if (matches.length !== 1) {
    throw new HttpError(
      matches.length > 1 ? 409 : 404,
      matches.length > 1
        ? 'Số điện thoại được liên kết với nhiều tài khoản. Vui lòng đăng nhập bằng email.'
        : 'Không tìm thấy tài khoản đang hoạt động với số điện thoại này.',
    );
  }

  if (!apiKey) {
    throw new HttpError(503, 'Máy chủ chưa cấu hình Firebase Web API key.');
  }
  const account = matches[0].data();
  const uid = matches[0].id;
  const authUser = await auth.getUser(uid);
  if (authUser.disabled || !hasPasswordProvider(authUser)) {
    throw new HttpError(403, 'Tài khoản này không thể đăng nhập bằng mật khẩu.');
  }

  const response = await fetchImpl(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(apiKey)}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: account.email.trim(),
        password,
        returnSecureToken: true,
      }),
    },
  );
  const signInResult = await response.json();
  if (!response.ok || signInResult.localId !== uid) {
    throw new HttpError(401, 'Số điện thoại hoặc mật khẩu không chính xác.');
  }

  return { customToken: await auth.createCustomToken(uid) };
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let totalBytes = 0;

    req.on('data', (chunk) => {
      totalBytes += chunk.length;
      if (totalBytes > 64 * 1024) {
        reject(new HttpError(413, 'Dữ liệu gửi lên quá lớn.'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      try {
        const raw = Buffer.concat(chunks).toString('utf8').trim();
        resolve(raw ? JSON.parse(raw) : {});
      } catch (_) {
        reject(new HttpError(400, 'Payload JSON không hợp lệ.'));
      }
    });
    req.on('error', reject);
  });
}

function sendJson(res, status, payload) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
  });
  res.end(JSON.stringify(payload));
}

function createServer({
  auth,
  firestore,
  apiKey = process.env.FIREBASE_WEB_API_KEY,
}) {
  const rateLimits = new Map();
  function isRateLimited(req, key, limit, windowMs) {
    const now = Date.now();
    const address = req.socket.remoteAddress || 'unknown';
    const entryKey = `${address}:${key}`;
    const previous = rateLimits.get(entryKey);
    if (!previous || now - previous.startedAt >= windowMs) {
      rateLimits.set(entryKey, { startedAt: now, count: 1 });
    } else {
      previous.count += 1;
      if (previous.count > limit) return true;
    }

    if (rateLimits.size > 10000) {
      for (const [candidate, entry] of rateLimits) {
        if (now - entry.startedAt >= windowMs) rateLimits.delete(candidate);
      }
    }
    return false;
  }

  return http.createServer(async (req, res) => {
    const reqUrl = new URL(req.url || '/', 'http://localhost');

    try {
      if (req.method === 'GET' && reqUrl.pathname === '/health') {
        sendJson(res, 200, { ok: true, service: 'viet-du-ky-password-reset' });
        return;
      }

      if (
        req.method === 'POST' &&
        reqUrl.pathname === '/api/auth/forgot-password/reset-by-phone'
      ) {
        if (isRateLimited(req, 'reset', 5, 15 * 60 * 1000)) {
          sendJson(res, 429, {
            error: 'Bạn đã thử quá nhiều lần. Vui lòng đợi 15 phút rồi thử lại.',
          });
          return;
        }
        const body = await readJsonBody(req);
        const result = await handleResetByPhone({
          email: body.email,
          phone: body.phone,
          auth,
          firestore,
        });
        sendJson(res, 200, result);
        return;
      }

      if (
        req.method === 'POST' &&
        reqUrl.pathname === '/api/auth/login/phone'
      ) {
        if (isRateLimited(req, 'phone-login', 20, 15 * 60 * 1000)) {
          sendJson(res, 429, {
            error: 'Bạn đã thử quá nhiều lần. Vui lòng đợi rồi thử lại.',
          });
          return;
        }
        const body = await readJsonBody(req);
        const result = await handlePhoneLogin({
          phone: body.phone,
          password: body.password,
          auth,
          firestore,
          apiKey,
        });
        sendJson(res, 200, result);
        return;
      }

      sendJson(res, 404, { error: 'Không tìm thấy endpoint.' });
    } catch (error) {
      if (error instanceof HttpError) {
        sendJson(res, error.status, { error: error.message });
        return;
      }
      console.error('Password reset server error:', error);
      sendJson(res, 500, {
        error:
          'Lỗi máy chủ khi xử lý Firebase Admin SDK. Hãy kiểm tra GOOGLE_APPLICATION_CREDENTIALS hoặc kết nối Firebase.',
      });
    }
  });
}

if (require.main === module) {
  initFirebaseAdmin();
  const port = Number(process.env.PORT || 8088);
  const host = process.env.HOST || '0.0.0.0';
  const server = createServer({
    auth: admin.auth(),
    firestore: admin.firestore(),
    apiKey: process.env.FIREBASE_WEB_API_KEY,
  });
  server.listen(port, host, () => {
    console.log(
      `[VietDuKy] Password Reset API running at http://${host}:${port} (project: ${resolveProjectId()})`,
    );
  });
}

module.exports = {
  HttpError,
  normalizeEmail,
  normalizePhone,
  handleResetByPhone,
  handlePhoneLogin,
  createServer,
};
