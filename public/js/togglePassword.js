function togglePassword() {
    if ($('.users-password-input').attr('type') === 'text') {
        $('.users-password-input').attr('type', 'password');
        $('#toggle-icon').addClass('fa-eye-slash');
        $('#toggle-icon').removeClass('fa-eye');
        $('#toggle-icon').parent().attr('aria-pressed', 'false');
    } else {
        $('.users-password-input').attr('type', 'text');
        $('#toggle-icon').addClass('fa-eye');
        $('#toggle-icon').parent().attr('aria-pressed', 'true');
        $('#toggle-icon').removeClass('fa-eye-slash');
    }
}
