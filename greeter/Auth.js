.pragma library

// what pam, its modules and greetd say, by what it is: the name of its text in theme/i18n.nix, or
// "" for anything else. greetd gives pam's own names for what went wrong ("authentication error:
// pam_acct_mgmt: acct_expired"); pam and its modules, sentences, in english. the first that fits
// is the one.
var kinds = [
    ["authLocked", /\blocked\b|\bunlock/i],
    ["authTooMany", /maxtries|maximum number of (re)?tries|too many/i],
    ["authAccountExpired", /acct_expired|account (has )?expired/i],
    ["authExpired", /new_authtok_reqd|authtok_expired|token.*(no longer valid|expired)|password (has )?expired|change your password/i],
    ["authSession", /session/i],
    ["authFailed", /auth_err|authentication failure|login incorrect|perm_denied|permission denied|user_unknown/i]
];

function kind(text) {
    const words = String(text);
    for (let i = 0; i < kinds.length; i++) {
        if (kinds[i][1].test(words))
            return kinds[i][0];
    }
    return "";
}

// what pam said went wrong in a try, kept for when greetd says it failed: an error that says what
// it was, not one that only says it failed, nor a notice.
function told(text, error, before) {
    const own = error ? kind(text) : "";
    return own !== "" && own !== "authFailed" ? own : before;
}

// what a failed try is shown as: greetd's own word, if it says more than that it failed; or else
// what pam said in the try, as pam_faillock says the account is locked and greetd no more than
// auth_err; or else a failure.
function failure(text, before) {
    const own = kind(text);
    return own !== "" && own !== "authFailed" ? own : before !== "" ? before : "authFailed";
}

// what the fingerprint reader says, by what it is: ready for a finger, or one it didn't recognise
// (pam_fprintd says that as an error, "failed to match fingerprint"); "" for anything not its.
function fingerprint(text, error) {
    if (!/finger|swipe/i.test(String(text)))
        return "";
    return error ? "fingerprintFailed" : "fingerprintReady";
}
