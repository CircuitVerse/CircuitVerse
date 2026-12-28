function togglePassword() {
    const toggleButton = $('#toggle-icon').closest('button');
    if ($('.users-password-input').attr('type') === 'text') {
        $('.users-password-input').attr('type', 'password');
        $('#toggle-icon').addClass('fa-eye-slash');
        $('#toggle-icon').removeClass('fa-eye');
        toggleButton.attr('aria-pressed', 'false');
        toggleButton.attr('aria-label', toggleButton.attr('data-show-password-label'));
    } else {
        $('.users-password-input').attr('type', 'text');
        $('#toggle-icon').addClass('fa-eye');
        toggleButton.attr('aria-pressed', 'true');
        toggleButton.attr('aria-label', toggleButton.attr('data-hide-password-label'));
        $('#toggle-icon').removeClass('fa-eye-slash');
    }
}
