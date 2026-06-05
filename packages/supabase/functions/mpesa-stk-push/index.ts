import { serve } from 'https://deno.land/x/sift@0.6.0/mod.ts';

const getEnv = (key: string) => {
  const value = Deno.env.get(key);
  if (!value) {
    throw new Error(`Missing required env var: ${key}`);
  }
  return value;
};

const makeTimestamp = () => {
  const date = new Date();
  const pad = (value: number) => String(value).padStart(2, '0');
  return `${date.getFullYear()}${pad(date.getMonth() + 1)}${pad(date.getDate())}${pad(date.getHours())}${pad(date.getMinutes())}${pad(date.getSeconds())}`;
};

const makePassword = (shortcode: string, passkey: string, timestamp: string) => {
  return btoa(`${shortcode}${passkey}${timestamp}`);
};

const darajaToken = async (baseUrl: string, consumerKey: string, consumerSecret: string) => {
  const auth = btoa(`${consumerKey}:${consumerSecret}`);
  const tokenResponse = await fetch(`${baseUrl}/oauth/v1/generate?grant_type=client_credentials`, {
    headers: {
      Authorization: `Basic ${auth}`,
    },
  });

  if (!tokenResponse.ok) {
    const text = await tokenResponse.text();
    throw new Error(`Failed to fetch Daraja token: ${text}`);
  }

  const json = await tokenResponse.json();
  return json.access_token as string;
};

const insertPayment = async (
  supabaseUrl: string,
  serviceRoleKey: string,
  orderId: string,
  studentId: string,
  amount: number,
  phoneNumber: string,
  checkoutRequestId: string,
) => {
  const response = await fetch(`${supabaseUrl}/rest/v1/payments`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
      Prefer: 'return=representation',
    },
    body: JSON.stringify({
      order_id: orderId,
      student_id: studentId,
      mpesa_checkout_request_id: checkoutRequestId,
      amount,
      phone_number: phoneNumber,
      status: 'pending',
      initiated_at: new Date().toISOString(),
    }),
  });

  if (!response.ok) {
    const error = await response.text();
    throw new Error(`Failed to insert payment row: ${error}`);
  }

  const [created] = await response.json();
  return created;
};

const getOrderStudentId = async (supabaseUrl: string, serviceRoleKey: string, orderId: string) => {
  const response = await fetch(`${supabaseUrl}/rest/v1/orders?id=eq.${orderId}&select=student_id`, {
    headers: {
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
    },
  });

  if (!response.ok) {
    const error = await response.text();
    throw new Error(`Failed to fetch order: ${error}`);
  }

  const rows = await response.json();
  if (!rows.length) {
    throw new Error(`Order not found: ${orderId}`);
  }

  return rows[0].student_id as string;
};

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ success: false, error: 'Method not allowed' }), { status: 405 });
  }

  try {
    const body = await req.json();
    const { order_id, phone, amount, account_reference } = body;

    if (!order_id || !phone || typeof amount !== 'number') {
      return new Response(JSON.stringify({ success: false, error: 'Missing required fields' }), { status: 400 });
    }

    const supabaseUrl = getEnv('SUPABASE_URL');
    const serviceRoleKey = getEnv('SUPABASE_SERVICE_ROLE_KEY');
    const baseUrl = getEnv('MPESA_BASE_URL');
    const consumerKey = getEnv('MPESA_CONSUMER_KEY');
    const consumerSecret = getEnv('MPESA_CONSUMER_SECRET');
    const shortcode = getEnv('MPESA_SHORTCODE');
    const passkey = getEnv('MPESA_PASSKEY');
    const callbackUrl = getEnv('MPESA_CALLBACK_URL');

    const studentId = await getOrderStudentId(supabaseUrl, serviceRoleKey, order_id);
    const accessToken = await darajaToken(baseUrl, consumerKey, consumerSecret);
    const timestamp = makeTimestamp();
    const password = makePassword(shortcode, passkey, timestamp);

    const stkPayload = {
      BusinessShortCode: shortcode,
      Password: password,
      Timestamp: timestamp,
      TransactionType: 'CustomerPayBillOnline',
      Amount: amount,
      PartyA: phone,
      PartyB: shortcode,
      PhoneNumber: phone,
      CallBackURL: callbackUrl,
      AccountReference: account_reference ?? order_id,
      TransactionDesc: 'Kazi Kitchen order payment',
    };

    const stkResponse = await fetch(`${baseUrl}/mpesa/stkpush/v1/processrequest`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(stkPayload),
    });

    const stkJson = await stkResponse.json();
    if (!stkResponse.ok) {
      return new Response(JSON.stringify({ success: false, error: stkJson }), { status: 502 });
    }

    const checkoutRequestId = stkJson.CheckoutRequestID ?? stkJson.checkoutRequestID;
    if (!checkoutRequestId) {
      return new Response(JSON.stringify({ success: false, error: 'Missing CheckoutRequestID from Daraja' }), { status: 502 });
    }

    await insertPayment(supabaseUrl, serviceRoleKey, order_id, studentId, amount, phone, checkoutRequestId);

    return new Response(JSON.stringify({ success: true, checkout_request_id: checkoutRequestId }), { status: 200 });
  } catch (error) {
    return new Response(JSON.stringify({ success: false, error: error instanceof Error ? error.message : 'Unknown error' }), { status: 500 });
  }
});
