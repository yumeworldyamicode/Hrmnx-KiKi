/* =========================================================
   KIKI / YUMEWORLDYAMI SUPABASE AUTHENTICATION
========================================================= */

/* =========================================================
   ELEMENTS
========================================================= */

const signupForm = document.getElementById("signup-form");
const emailInput = document.getElementById("email");
const passwordInput = document.getElementById("password");
const googleButton = document.getElementById("google-btn");
const message = document.getElementById("message");
const KIKI_DEFAULT_AVATAR = "images/default-avatar.svg";


/* =========================================================
   MESSAGE HELPER
========================================================= */

function showMessage(text, type = "") {

    message.textContent = text;

    message.className = "status-message";

    if (type) {
        message.classList.add(type);
    }

}


/* =========================================================
   EMAIL SIGN UP
========================================================= */

let authMode = "signup";
const authModeToggle = document.getElementById("auth-mode-toggle");
function renderAuthMode() {
    const creating = authMode === "signup";
    document.querySelector(".auth-container h2").textContent = creating ? "Log In or Sign Up" : "Log In";
    signupForm.querySelector('button[type="submit"]').textContent = creating ? "Create account" : "Log in";
    passwordInput.autocomplete = creating ? "new-password" : "current-password";
    authModeToggle.textContent = creating ? "Already have an account? Log in" : "New to KiKi? Create an account";
    showMessage("");
}
authModeToggle.addEventListener("click", () => {
    authMode = authMode === "signup" ? "login" : "signup";
    renderAuthMode();
});
signupForm.addEventListener("submit", async function(event) {
    event.preventDefault();
    const email = emailInput.value.trim();
    const password = passwordInput.value;
    if (!email || !password) {
        showMessage("Please enter your email and password.", "error");
        return;
    }
    showMessage(authMode === "signup" ? "Creating your account..." : "Signing you in...", "loading");
    try {
        const result = authMode === "signup"
            ? await supabaseClient.auth.signUp({
                email, password,
                options: {
                    data: { avatar_url: KIKI_DEFAULT_AVATAR },
                    emailRedirectTo: window.location.origin + "/"
                }
            })
            : await supabaseClient.auth.signInWithPassword({ email, password });
        const { data, error } = result;
        if (error) {
            console.error(error);
            showMessage(error.message, "error");
            return;
        }
        if (authMode === "signup" && data.user && !data.session) {
            showMessage("Account created! Please check your email to verify your account.", "success");
            return;
        }
        if (data.session) {
            showMessage(authMode === "signup" ? "Account created! Redirecting..." : "Successfully logged in! Redirecting...", "success");
            setTimeout(() => { window.location.href = "index.html"; }, 700);
        }
    } catch (error) {
        console.error(error);
        showMessage(error.message || "Something went wrong. Please try again.", "error");
    }
});
renderAuthMode();


/* =========================================================
   GOOGLE LOGIN
========================================================= */

googleButton.addEventListener("click", async function() {

    showMessage(
        "Connecting to Google...",
        "loading"
    );


    try {

        const { error } =
            await supabaseClient.auth.signInWithOAuth({

                provider: "google",

                options: {
                    redirectTo:
                        window.location.origin + "/"
                }

            });


        if (error) {

            console.error(error);

            showMessage(
                error.message,
                "error"
            );

        }

    } catch (error) {

        console.error(error);

        showMessage(
            "Unable to connect to Google.",
            "error"
        );

    }

});