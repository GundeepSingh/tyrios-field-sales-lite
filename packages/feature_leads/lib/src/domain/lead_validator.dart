class LeadValidator {
  const LeadValidator();

  static final _indianMobile = RegExp(r'^[6-9]\d{9}$');

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name is required';
    }
    return null;
  }

  String? validateCompany(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Company is required';
    }
    return null;
  }

  String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) {
      return 'Phone is required';
    }
    if (!_indianMobile.hasMatch(phone)) {
      return 'Enter a valid Indian mobile number';
    }
    return null;
  }

  String? validate({
    required String name,
    required String company,
    required String phone,
  }) {
    return validateName(name) ??
        validateCompany(company) ??
        validatePhone(phone);
  }
}
