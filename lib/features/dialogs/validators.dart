bool validateText(String value, {int min = 1}) => value.trim().length >= min;
bool validateMoney(String value) => (double.tryParse(value) ?? -1) >= 0;
bool validateInt(String value, {int min = 0}) =>
    (int.tryParse(value) ?? min - 1) >= min;
