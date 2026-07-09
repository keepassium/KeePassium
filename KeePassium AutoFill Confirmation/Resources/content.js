//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

(function() {
    'use strict';

    const extensionAPI = typeof browser !== 'undefined'
        ? browser
        : (typeof chrome !== 'undefined' ? chrome : null);
    const FALLBACK_CONFIRM_MESSAGE = 'Submit credentials?';

    function getLocalizedConfirmMessage() {
        try {
            if (extensionAPI && extensionAPI.i18n && typeof extensionAPI.i18n.getMessage === 'function') {
                const message = extensionAPI.i18n.getMessage('autoFillConfirmationQuestion');
                if (message) {
                    return message;
                }
            }
        } catch (err) {
            // i18n API failed, use fallback
        }
        return FALLBACK_CONFIRM_MESSAGE;
    }

    // Lightweight detector for a login form: does the form have a password field?
    function shouldConfirmSubmission(form) {
        if (!form || !(form instanceof HTMLFormElement)) {
            return false;
        }
        const hasPasswordField = form.querySelector('input[type="password"]') !== null;
        return hasPasswordField;
    }

    function handleFormSubmissionEvent(event) {
        const form = event.target;

        if (shouldConfirmSubmission(form)) {
            try {
                const userConfirmed = confirm(getLocalizedConfirmMessage());
                if (!userConfirmed) {
                    // User wants to continue editing - prevent submission
                    event.preventDefault();
                    event.stopPropagation();
                    event.stopImmediatePropagation();
                }
            } catch (err) {
                console.error('[KeePassium] Error showing confirmation:', err);
            }
        }
    }

    // Listen for form submissions
    document.addEventListener('submit', handleFormSubmissionEvent, { "capture": true });
})();
