// Keep Brevo's submit handler behind the invisible CAPTCHA, including for Enter and autofill.
(() => {
  const form = document.getElementById('sib-form');
  const error = document.getElementById('error-message');
  const captcha = form.querySelector('.g-recaptcha');
  let loading;
  let ready = false;
  let pendingSubmit = false;
  let widget;

  function loadScript(url) {
    return new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.onload = resolve;
      script.onerror = reject;
      script.src = url;
      document.head.append(script);
    });
  }

  async function initialize() {
    if (widget === undefined) {
      if (!window.grecaptcha?.render) {
        let timeout;
        await new Promise((resolve, reject) => {
          timeout = setTimeout(() => reject(new Error('CAPTCHA timed out')), 15000);
          window.newsletterCaptchaReady = resolve;
          loadScript('https://www.google.com/recaptcha/api.js?render=explicit&onload=newsletterCaptchaReady&hl='
            + document.documentElement.lang).catch(reject);
        }).finally(() => clearTimeout(timeout));
      }
      widget = grecaptcha.render(captcha, {
        sitekey: captcha.dataset.sitekey,
        size: 'invisible',
        callback: (token) => window.invisibleCaptchaCallback(token)
      });
    }
    await loadScript('https://sibforms.com/forms/end-form/build/main.js');
    form.noValidate = false;
    ready = true;
    if (pendingSubmit) form.requestSubmit();
  }

  function prepare() {
    if (loading) return;
    error.classList.remove('sib-form-message-panel--active');
    loading = initialize().catch(() => {
      loading = undefined;
      pendingSubmit = false;
      error.classList.add('sib-form-message-panel--active');
    });
  }

  form.addEventListener('focusin', prepare, { once: true });
  form.addEventListener('submit', (event) => {
    if (ready) return;
    event.preventDefault();
    event.stopImmediatePropagation();
    pendingSubmit = true;
    prepare();
  }, true);
})();
