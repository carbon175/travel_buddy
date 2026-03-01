import 'package:flutter/material.dart';
import 'package:translator/translator.dart';

class LanguageTranslationPage extends StatefulWidget {
  const LanguageTranslationPage({super.key});

  @override
  State<LanguageTranslationPage> createState() => _LanguageTranslationPageState();
}

class _LanguageTranslationPageState extends State<LanguageTranslationPage> {
  final List<Map<String, String>> languages = [
    {'name': 'English', 'code': 'en', 'flagUrl': 'https://flagcdn.com/w320/gb.png'},
    {'name': 'Malay', 'code': 'ms', 'flagUrl': 'https://flagcdn.com/w320/my.png'},
    {'name': 'Chinese', 'code': 'zh-cn', 'flagUrl': 'https://flagcdn.com/w320/cn.png'},
    {'name': 'Hindi', 'code': 'hi', 'flagUrl': 'https://flagcdn.com/w320/in.png'},
    {'name': 'Thai', 'code': 'th', 'flagUrl': 'https://flagcdn.com/w320/th.png'},
    {'name': 'French', 'code': 'fr', 'flagUrl': 'https://flagcdn.com/w320/fr.png'},
    {'name': 'Spanish', 'code': 'es', 'flagUrl': 'https://flagcdn.com/w320/es.png'},
    {'name': 'Japanese', 'code': 'ja', 'flagUrl': 'https://flagcdn.com/w320/jp.png'},
    {'name': 'Korean', 'code': 'ko', 'flagUrl': 'https://flagcdn.com/w320/kr.png'},
  ];

  Map<String, String> originLanguage = {'name': 'English', 'code': 'en', 'flagUrl': 'https://flagcdn.com/w320/gb.png'};
  Map<String, String> destinationLanguage = {'name': 'Malay', 'code': 'ms', 'flagUrl': 'https://flagcdn.com/w320/my.png'};
  String output = "";
  final TextEditingController languageController = TextEditingController();

  final TextStyle commonTextStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.normal,
    color: Colors.indigo[900],
  );

  void translate(String src, String dest, String input) async {
    if (input.isEmpty) return;
    GoogleTranslator translator = GoogleTranslator();
    var translation = await translator.translate(input, from: src, to: dest);
    setState(() {
      output = translation.text;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Language Translator"),
        backgroundColor: Colors.indigo[900],
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center, 
          crossAxisAlignment: CrossAxisAlignment.center, 
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Column(
                  children: [
                    ClipOval(
                      child: Image.network(
                        originLanguage['flagUrl']!,
                        width: 60,
                        height: 60, // Set height to match width for a perfect circle
                        fit: BoxFit.cover, // Ensures the image fills the circular frame
                        errorBuilder: (context, error, stackTrace) => Icon(Icons.flag, size: 40, color: Colors.grey),
                      ),
                    ),

                    DropdownButton<Map<String, String>>(
                      value: languages.firstWhere(
                        (language) => language['code'] == originLanguage['code'],
                        orElse: () => languages[0],
                      ),
                      items: languages.map((language) {
                        return DropdownMenuItem<Map<String, String>>(
                          value: language,
                          child: Row(
                            children: [
                              Image.network(
                                language['flagUrl']!,
                                width: 24,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.flag, size: 24, color: Colors.grey),
                              ),
                              SizedBox(width: 8),
                              Text(language['name']!, style: commonTextStyle),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          originLanguage = newValue!;
                        });
                      },
                    ),
                  ],
                ),
                Icon(Icons.arrow_right_alt, color: Colors.indigo[900], size: 30),
                SizedBox(width: 20),
                Column(
                  children: [
                       ClipOval(
                      child: Image.network(
                        destinationLanguage['flagUrl']!,
                        width: 60, 
                        height: 60, // Set height to match width for a perfect circle
                        fit: BoxFit.cover, // Ensures the image fills the circular frame
                        errorBuilder: (context, error, stackTrace) => Icon(Icons.flag, size: 40, color: Colors.grey),
                      ),
                    ),
                    DropdownButton<Map<String, String>>(
                      value: languages.firstWhere(
                        (language) => language['code'] == destinationLanguage['code'],
                        orElse: () => languages[1],
                      ),
                      items: languages.map((language) {
                        return DropdownMenuItem<Map<String, String>>(
                          value: language,
                          child: Row(
                            children: [
                              Image.network(
                                language['flagUrl']!,
                                width: 24,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.flag, size: 24, color: Colors.grey),
                              ),
                              SizedBox(width: 8),
                              Text(language['name']!, style: commonTextStyle),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          destinationLanguage = newValue!;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Colors.indigo[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: languageController,
                decoration: InputDecoration(
                  hintText: "Enter text to translate",
                  hintStyle: commonTextStyle.copyWith(color: Colors.grey),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.indigo),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                style: commonTextStyle,
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: 20),
            SizedBox(
              width:double.infinity,
              child: Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.indigo[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color.fromRGBO(26, 35, 126, 1)),
                ),
                child: Text(
                  output.isNotEmpty ? output : "Your translation will appear here",
                  style: commonTextStyle,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  translate(
                    originLanguage['code']!,
                    destinationLanguage['code']!,
                    languageController.text,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo[900],
                  padding: EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text("Translate", style: commonTextStyle.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
