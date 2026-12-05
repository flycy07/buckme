// BuckMe: serve the compiled app and never let the phone keep an old HTML shell.
const PKPASS_TYPE = 'application/vnd.apple.pkpass';

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const response = await env.ASSETS.fetch(request);
    const isShell = url.pathname === '/' || url.pathname.endsWith('.html');
    const isPass = url.pathname.toLowerCase().endsWith('.pkpass');
    if (!isShell && !isPass) return response;
    const headers = new Headers(response.headers);
    if (isPass) {
      // Safari only offers "Add to Wallet" when the pass comes with this type.
      headers.set('content-type', PKPASS_TYPE);
      headers.set('cache-control', 'no-cache');
    } else {
      headers.set('cache-control', 'no-cache, must-revalidate');
    }
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers,
    });
  },
};
