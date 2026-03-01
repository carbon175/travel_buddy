import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class CurrencyConverterPage extends StatefulWidget {
  @override
  _CurrencyConverterPageState createState() => _CurrencyConverterPageState();
}

class _CurrencyConverterPageState extends State<CurrencyConverterPage> {
  final TextEditingController txtFromCurrency = TextEditingController();
  String fromCurrency = 'USD';
  String toCurrency = 'MYR';
  double exchangeRate = 0.0;
  String dateString = '';
  String convertedValue = '';
  bool isLoading = false;

  final List<String> countryCodes = [
    "AUD", "BGN", "BRL", "CAD", "CHF", "CNY", "CZK", "DKK",
    "GBP", "HKD", "HUF", "IDR", "ILS", "INR", "ISK", "JPY",
    "KRW", "MXN", "MYR", "NOK", "NZD", "PHP", "PLN", "RON",
    "SEK", "SGD", "THB", "TRY", "USD", "ZAR"
  ];

  final List<String> countryNames = [
    "Australian Dollar", "Bulgarian Lev", "Brazilian Real", "Canadian Dollar",
    "Swiss Franc", "Chinese Yuan", "Czech Koruna", "Danish Krone",
    "British Pound", "Hong Kong Dollar", "Hungarian Forint", "Indonesian Rupiah",
    "Israeli New Sheqel", "Indian Rupee", "Icelandic Króna", "Japanese Yen",
    "South Korean Won", "Mexican Peso", "Malaysian Ringgit", "Norwegian Krone",
    "New Zealand Dollar", "Philippine Peso", "Polish Zloty", "Romanian Leu",
    "Swedish Krona", "Singapore Dollar", "Thai Baht", "Turkish Lira",
    "US Dollar", "South African Rand"
  ];

  @override
  void initState() {
    super.initState();
    fetchExchangeRate();
    fetchUpdatedDate();
  }

  Future<void> fetchExchangeRate() async {
    setState(() {
      isLoading = true;
    });
    try {
      final response = await http.get(
          Uri.parse('https://api.frankfurter.app/latest?from=$fromCurrency&to=$toCurrency'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          exchangeRate = data['rates'][toCurrency];
        });
        if (txtFromCurrency.text.isNotEmpty) {
          performConversion();
        }
      } else {
        showError('Failed to fetch exchange rate');
      }
    } catch (e) {
      showError('Error: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchUpdatedDate() async {
    try {
      final response = await http.get(Uri.parse('https://api.frankfurter.app/latest'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          dateString = data['date'];
        });
      }
    } catch (e) {
      showError('Error fetching date');
    }
  }

  void performConversion() {
    if (txtFromCurrency.text.isEmpty) return;
    final amount = double.tryParse(txtFromCurrency.text);
    if (amount != null && exchangeRate != 0) {
      setState(() {
        final result = amount * exchangeRate;
        convertedValue = result.toStringAsFixed(3);
      });
    } else {
      showError('Invalid input');
    }
  }

  void swapCurrencies() {
    setState(() {
      final temp = fromCurrency;
      fromCurrency = toCurrency;
      toCurrency = temp;
      txtFromCurrency.clear();
      convertedValue = '';
    });
    fetchExchangeRate();
  }

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

 @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      centerTitle: true,
      title: Text('Currency Converter'),
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center, 
          crossAxisAlignment: CrossAxisAlignment.center, 
          children: [
            buildCurrencyDropdown(fromCurrency, (value) {
              setState(() {
                fromCurrency = value!;
                fetchExchangeRate();
              });
            }),
            SizedBox(height: 40),
            TextField(
              controller: txtFromCurrency,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                ),
                hintText: "Amount",
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) => performConversion(),
            ),
            SizedBox(height: 40),
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue[100],
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 2,
                  ),
                ],
              ),
              child: IconButton(
                iconSize: 50,
                icon: Icon(Icons.swap_vert, color: Colors.indigo[900]),
                onPressed: swapCurrencies,
              ),
            ),
            SizedBox(height: 40),
            buildCurrencyDropdown(toCurrency, (value) {
              setState(() {
                toCurrency = value!;
                fetchExchangeRate();
              });
            }),
            SizedBox(height: 40),
            if (convertedValue.isNotEmpty)
              Text(
                'Converted Value: $convertedValue $toCurrency',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            SizedBox(height: 40),
            if (isLoading)
              CircularProgressIndicator(),
            if (dateString.isNotEmpty)
              Text(
                'Rates as of $dateString',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
          ],
        ),
      ),
    ),
  );
}


  Widget buildCurrencyDropdown(String selectedCurrency, ValueChanged<String?> onChanged) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: const Color.fromARGB(255, 230, 241, 250),  // 背景颜色
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: Colors.indigo[400]!, // 边框颜色
        width: 1,
      ),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: selectedCurrency,
        items: countryCodes.map((code) {
          final flagUrl = 'https://flagcdn.com/48x36/${code.substring(0, 2).toLowerCase()}.png';
          return DropdownMenuItem(
            value: code,
            child: Row(
              children: [
                Image.network(
                  flagUrl,
                  width: 24,
                  height: 24,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(Icons.flag, color: Colors.grey);
                  },
                ),
                SizedBox(width: 12),
                Text(
                  '$code (${countryNames[countryCodes.indexOf(code)]})',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        }).toList(),
        onChanged: onChanged,
        dropdownColor: Colors.white,  // 下拉菜单背景颜色
        icon: Icon(Icons.arrow_drop_down, color: Colors.grey[600]),
        isExpanded: true,
        style: TextStyle(
          color: Colors.black,
          fontSize: 16,
        ),
      ),
    ),
  );
}

}
