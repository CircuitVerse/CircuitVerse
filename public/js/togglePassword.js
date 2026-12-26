function togglePassword() {
    const input = $('.users-password-input');
    const icon = $('#toggle-icon');
    const button = $('.password-toggle-btn');

    if (input.attr('type') === 'text') {
        input.attr('type', 'password');
        icon.addClass('fa-eye-slash').removeClass('fa-eye');
        button.attr('aria-pressed', 'false').attr('aria-label', 'Show password');
    } else {
        input.attr('type', 'text');
        icon.addClass('fa-eye').removeClass('fa-eye-slash');
        button.attr('aria-pressed', 'true').attr('aria-label', 'Hide password');
    }
}
