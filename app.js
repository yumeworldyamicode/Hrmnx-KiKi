/* =========================================================
   KIKI AUTHENTICATION
   Uses the shared Hrmnx Supabase project and auth session.
========================================================= */

(() => {
  "use strict";

  const client = window.supabaseClient;
  const params = new URLSearchParams(window.location.search);
  const isRecovery = params.get("mode") === "recovery";

  const authPanel = document.getElementById("auth-panel");
  const recoveryPanel = document.getElementById("recovery-panel");
  const authForm = document.getElementById("auth-form");
  const recoveryForm = document.getElementById("recovery-form");
  const emailInput = document.getElementById("email");
  const passwordInput = document.getElementById("password");
  const message = document.getElementById("message");
  const submitButton = document.getElementById("submit-button");
  const googleButton = document.getElementById("google-btn");
  const forgotButton = document.getElementById("forgot-button");
  const signinTab = document.getElementById("signin-tab");
  const signupTab = document.getElementById("signup-tab");
  const passwordToggle = document.getElementById("password-toggle");

  let mode = "signin";

  function setMessage(text, type = "") {
    message.textContent = text || "";
    message.className = "status" + (type ? " " + type : "");
  }

  function setBusy(button, busy, busyText, idleText) {
    button.disabled = busy;
    button.textContent = busy ? busyText : idleText;
  }

  function safeReturnTarget() {
    const fallback = new URL("/", window.location.origin);
    const requested = params.get("next");
    if (!requested) return fallback;

    try {
      const target = new URL(requested, window.location.origin);
      if (target.origin === window.location.origin) return target;

      const host = target.hostname.toLowerCase();
      const trustedHrmnxHost =
        target.protocol === "https:" &&
        (
          host === "hrmnx.site" ||
          host.endsWith(".hrmnx.site") ||
          host === "yumeworldyamicode.github.io"
        );

      return trustedHrmnxHost ? target : fallback;
    } catch {
      return fallback;
    }
  }

  function callbackUrl(extraParams = {}) {
    const url = new URL(window.location.href);
    url.hash = "";
    Object.entries(extraParams).forEach(([key, value]) => {
      url.searchParams.set(key, value);
    });
    return url.href;
  }

  async function redirectAfterAuth() {
    const target = safeReturnTarget();

    if (target.origin !== window.location.origin) {
      try {
        const { data, error } = await client.auth.getSession();
        if (error) throw error;
        if (!data.session) throw new Error("No active Hrmnx session is available.");

        // Tokens travel in the URL fragment (never in the HTTP request).
        // The receiving Hrmnx app immediately exchanges them for its own session
        // and removes the fragment from browser history.
        target.hash = new URLSearchParams({
          hrmnx_access_token: data.session.access_token,
          hrmnx_refresh_token: data.session.refresh_token,
          hrmnx_token_type: data.session.token_type || "bearer"
        }).toString();
      } catch (error) {
        console.error("Hrmnx sign-in handoff failed:", error);
        setMessage("Your sign-in worked, but we couldn't connect the destination app. Please try again.", "error");
        return;
      }
    }

    window.location.replace(target.href);
  }

  function setMode(nextMode) {
    mode = nextMode;
    const signingUp = mode === "signup";

    signinTab.setAttribute("aria-pressed", String(!signingUp));
    signupTab.setAttribute("aria-pressed", String(signingUp));
    document.getElementById("page-title").textContent =
      signingUp ? "Join the community!" : "Welcome back!";
    document.getElementById("page-intro").textContent =
      signingUp
        ? "Create your KiKi account and join the conversation."
        : "Sign in to keep up with your community.";
    submitButton.textContent = signingUp ? "Create account" : "Log in";
    passwordInput.autocomplete = signingUp ? "new-password" : "current-password";
    document.getElementById("forgot-row").hidden = signingUp;
    setMessage("");
  }

  signinTab.addEventListener("click", () => setMode("signin"));
  signupTab.addEventListener("click", () => setMode("signup"));
  if (params.get("mode") === "signup") setMode("signup");

  passwordToggle.addEventListener("click", () => {
    const showing = passwordInput.type === "text";
    passwordInput.type = showing ? "password" : "text";
    passwordToggle.textContent = showing ? "SHOW" : "HIDE";
    passwordToggle.setAttribute("aria-label", showing ? "Show password" : "Hide password");
    passwordToggle.setAttribute("aria-pressed", String(!showing));
  });

  authForm.addEventListener("submit", async event => {
    event.preventDefault();
    setMessage("");

    if (!emailInput.checkValidity()) {
      emailInput.reportValidity();
      return;
    }

    const email = emailInput.value.trim();
    const password = passwordInput.value;

    if (!password) {
      setMessage("Please enter your password.", "error");
      passwordInput.focus();
      return;
    }

    if (mode === "signup" && password.length < 8) {
      setMessage("Please use a password with at least 8 characters.", "error");
      passwordInput.focus();
      return;
    }

    setBusy(submitButton, true, mode === "signup" ? "Creating account..." : "Signing in...", mode === "signup" ? "Create account" : "Log in");

    try {
      if (mode === "signin") {
        const { error } = await client.auth.signInWithPassword({ email, password });
        if (error) throw error;

        setMessage("You're signed in. Taking you back to KiKi...", "success");
        window.setTimeout(redirectAfterAuth, 450);
        return;
      }

      const { data, error } = await client.auth.signUp({
        email,
        password,
        options: {
          emailRedirectTo: callbackUrl()
        }
      });

      if (error) throw error;

      if (data.session) {
        setMessage("Your account is ready. Taking you to KiKi...", "success");
        window.setTimeout(redirectAfterAuth, 450);
      } else {
        setMessage("Your account has been created. Check your email to confirm your address, then log in.", "success");
        passwordInput.value = "";
      }
    } catch (error) {
      console.error("KiKi authentication error:", error);
      setMessage(error.message || "We couldn't complete that request. Please try again.", "error");
    } finally {
      submitButton.disabled = false;
      submitButton.textContent = mode === "signup" ? "Create account" : "Log in";
    }
  });

  forgotButton.addEventListener("click", async () => {
    setMessage("");

    if (!emailInput.checkValidity()) {
      setMessage("Enter your email address first, and we'll send you a reset link.", "error");
      emailInput.focus();
      return;
    }

    forgotButton.disabled = true;
    try {
      const redirectTo = callbackUrl({ mode: "recovery" });
      const { error } = await client.auth.resetPasswordForEmail(
        emailInput.value.trim(),
        { redirectTo }
      );
      if (error) throw error;
      setMessage("If an account exists for that address, a password reset link is on its way.", "success");
    } catch (error) {
      console.error("KiKi password reset error:", error);
      setMessage(error.message || "We couldn't send a reset email. Please try again.", "error");
    } finally {
      forgotButton.disabled = false;
    }
  });

  googleButton.addEventListener("click", async () => {
    setMessage("");
    googleButton.disabled = true;

    try {
      const { error } = await client.auth.signInWithOAuth({
        provider: "google",
        options: { redirectTo: callbackUrl() }
      });
      if (error) throw error;
    } catch (error) {
      console.error("KiKi Google sign-in error:", error);
      setMessage(error.message || "Google sign-in is currently unavailable.", "error");
      googleButton.disabled = false;
    }
  });

  recoveryForm.addEventListener("submit", async event => {
    event.preventDefault();
    const newPassword = document.getElementById("new-password").value;
    const confirmPassword = document.getElementById("confirm-password").value;
    const recoverySubmit = document.getElementById("recovery-submit");

    if (newPassword.length < 8) {
      setMessage("Please use a password with at least 8 characters.", "error");
      return;
    }
    if (newPassword !== confirmPassword) {
      setMessage("Those passwords don't match yet.", "error");
      return;
    }

    setBusy(recoverySubmit, true, "Updating...", "Update password");
    try {
      const { error } = await client.auth.updateUser({ password: newPassword });
      if (error) throw error;
      setMessage("Your password has been updated. Taking you to KiKi...", "success");
      window.setTimeout(redirectAfterAuth, 700);
    } catch (error) {
      console.error("KiKi password update error:", error);
      setMessage(error.message || "We couldn't update your password. Please try again.", "error");
      setBusy(recoverySubmit, false, "Updating...", "Update password");
    }
  });

  async function initialize() {
    if (!client) {
      setMessage("KiKi couldn't connect to the account service. Please refresh and try again.", "error");
      return;
    }

    if (isRecovery) {
      authPanel.hidden = true;
      recoveryPanel.hidden = false;
      document.getElementById("page-title").textContent = "Choose a new password";
      document.getElementById("page-intro").textContent = "Set a new password for your KiKi account.";
      return;
    }

    try {
      const { data, error } = await client.auth.getSession();
      if (error) throw error;

      if (data.session) {
        setMessage("You're already signed in. Taking you to KiKi...", "success");
        window.setTimeout(redirectAfterAuth, 350);
      }
    } catch (error) {
      console.error("KiKi session check error:", error);
      setMessage("We couldn't check your sign-in status. You can still try logging in.", "error");
    }
  }

  initialize();
})();
