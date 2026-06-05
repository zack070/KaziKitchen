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

  const text = await response.text();
  const json = text ? JSON.parse(text) : null;
  return { ok: response.ok, json, status: response.status, text };
};

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ success: false, error: 'Method not allowed' }), { status: 405 });
  }

  try {
    const body = await req.json();
    const callback = body?.Body?.stkCallback ?? body?.stkCallback ?? body;
    const checkoutRequestId = callback?.CheckoutRequestID ?? callback?.checkoutRequestID;
    const resultCode = callback?.ResultCode ?? callback?.resultCode;
    const resultDesc = callback?.ResultDesc ?? callback?.resultDesc ?? 'Unknown';

    if (!checkoutRequestId || typeof resultCode === 'undefined') {
      return new Response(JSON.stringify({ success: false, error: 'Invalid callback payload' }), { status: 400 });
    }

    const supabaseUrl = getEnv('SUPABASE_URL');
    const serviceRoleKey = getEnv('SUPABASE_SERVICE_ROLE_KEY');

    const lookup = await makeSupabaseRequest(
      supabaseUrl,
      serviceRoleKey,
      `/rest/v1/payments?mpesa_checkout_request_id=eq.${checkoutRequestId}&select=id,order_id,student_id,status`,
      'GET',
    );

    if (!lookup.ok || !Array.isArray(lookup.json) || lookup.json.length === 0) {
      return new Response(JSON.stringify({ success: false, error: 'Payment record not found' }), { status: 404 });
    }

    const payment = lookup.json[0];
    const isConfirmed = Number(resultCode) === 0;
    const status = isConfirmed ? 'confirmed' : 'failed';
    const mpesaReference = callback?.CallbackMetadata?.Item?.find((item: any) => item.Name === 'MpesaReceiptNumber')?.Value ?? null;

    const updatePayment = await makeSupabaseRequest(
      supabaseUrl,
      serviceRoleKey,
      `/rest/v1/payments?id=eq.${payment.id}`,
      'PATCH',
      {
        status,
        mpesa_reference: mpesaReference,
        failure_reason: isConfirmed ? null : resultDesc,
        confirmed_at: isConfirmed ? new Date().toISOString() : null,
      },
    );

    if (!updatePayment.ok) {
      return new Response(JSON.stringify({ success: false, error: 'Failed to update payment record' }), { status: 500 });
    }

    if (isConfirmed && payment.order_id) {
      const updateOrder = await makeSupabaseRequest(
        supabaseUrl,
        serviceRoleKey,
        `/rest/v1/orders?id=eq.${payment.order_id}`,
        'PATCH',
        {
          status: 'confirmed',
          confirmed_at: new Date().toISOString(),
        },
      );

      if (!updateOrder.ok) {
        return new Response(JSON.stringify({ success: false, error: 'Failed to update order status' }), { status: 500 });
      }
    }

    return new Response(JSON.stringify({ success: true }), { status: 200 });
  } catch (error) {
    return new Response(JSON.stringify({ success: false, error: error instanceof Error ? error.message : 'Unknown error' }), { status: 500 });
  }
});
