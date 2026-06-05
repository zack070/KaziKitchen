import { serve } from 'https://deno.land/x/sift@0.6.0/mod.ts';

const getEnv = (key: string) => {
  const value = Deno.env.get(key);
  if (!value) {
    throw new Error(`Missing required env var: ${key}`);
  }
  return value;
};

const makeSupabaseRequest = async (
  supabaseUrl: string,
  serviceRoleKey: string,
  path: string,
  method: string,
  body?: unknown,
) => {
  const response = await fetch(`${supabaseUrl}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
    },
    body: body ? JSON.stringify(body) : undefined,
  });

  const json = response.headers.get('content-type')?.includes('application/json')
    ? await response.json()
    : null;
  return { ok: response.ok, status: response.status, json };
};

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ success: false, error: 'Method not allowed' }), { status: 405 });
  }

  try {
    const body = await req.json();
    const { user_id, title, body: message } = body;

    if (!user_id || !title || !message) {
      return new Response(JSON.stringify({ success: false, error: 'Missing notification payload' }), { status: 400 });
    }

    const supabaseUrl = getEnv('SUPABASE_URL');
    const serviceRoleKey = getEnv('SUPABASE_SERVICE_ROLE_KEY');
    const firebaseKey = getEnv('FIREBASE_SERVER_KEY');

    const userResponse = await makeSupabaseRequest(
      supabaseUrl,
      serviceRoleKey,
      `/rest/v1/users?id=eq.${user_id}&select=fcm_token`,
      'GET',
    );

    if (!userResponse.ok || !Array.isArray(userResponse.json) || userResponse.json.length === 0) {
      return new Response(JSON.stringify({ success: false, error: 'User not found or no FCM token configured' }), { status: 404 });
    }

    const fcmToken = userResponse.json[0]?.fcm_token;
    if (!fcmToken) {
      return new Response(JSON.stringify({ success: false, error: 'User has no FCM token configured' }), { status: 400 });
    }

    const fcmResponse = await fetch('https://fcm.googleapis.com/fcm/send', {
      method: 'POST',
      headers: {
        Authorization: `key=${firebaseKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        to: fcmToken,
        notification: {
          title,
          body: message,
        },
        data: {
          user_id,
        },
      }),
    });

    const fcmJson = await fcmResponse.json();
    if (!fcmResponse.ok) {
      return new Response(JSON.stringify({ success: false, error: fcmJson }), { status: 502 });
    }

    return new Response(JSON.stringify({ success: true, result: fcmJson }), { status: 200 });
  } catch (error) {
    return new Response(JSON.stringify({ success: false, error: error instanceof Error ? error.message : 'Unknown error' }), { status: 500 });
  }
});
