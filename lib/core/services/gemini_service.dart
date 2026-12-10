import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syllago_ai/core/constants/app_constants.dart';

class GeminiService {
  static String? _apiKey;

  /// Set the API key programmatically
  static void setApiKey(String key) {
    _apiKey = key;
  }

  static String? get apiKey {
    if (_apiKey != null && _apiKey!.isNotEmpty) return _apiKey;
    if (dotenv.isInitialized) {
      final dotEnvKey = (dotenv.env['GEMINI_API_KEY'] ?? '').trim();
      if (dotEnvKey.isNotEmpty && dotEnvKey != 'your_gemini_api_key_here') {
        return dotEnvKey;
      }
    }
    // For web/mobile builds, use a compile-time constant if available
    const envKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
    if (envKey.isNotEmpty) return envKey;
    return null;
  }

  static Future<String> generateResponse(String prompt) async {
    final key = apiKey;
    if (key == null || key.isEmpty) {
      // Mock / Simulated AI response when API key is missing
      await Future.delayed(const Duration(milliseconds: 300));
      return _getMockResponse(prompt);
    }

    try {
      final model = GenerativeModel(
        model: AppConstants.geminiApiModel,
        apiKey: key,
      );
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'No response returned from Gemini.';
    } catch (e) {
      return 'Error connecting to Gemini: $e\n\n*(Syllago AI failed to contact the model. Verify your GEMINI_API_KEY)*';
    }
  }

  static String _getMockResponse(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('translate')) {
      return _getMockTranslation(prompt);
    } else if (lower.contains('hello') || lower.contains('hi')) {
      return 'Hello! I am **Syllago AI**, your complete AI learning and productivity companion. How can I help you study, design Flutter UIs, or write code today?\n\nTry asking me about:\n- **Flutter code examples**\n- **Binary Search complexity**\n- **How does a database transaction work?**';
    } else if (lower.contains('resume') || lower.contains('ats')) {
      return _getMockResumeContent(prompt);
    } else if (lower.contains('explain') ||
        lower.contains('debug') ||
        lower.contains('optimize') ||
        lower.contains('convert') ||
        lower.contains('test') ||
        lower.contains('document')) {
      return _getMockCodeAnalysis(prompt);
    } else if (lower.contains('lesson') ||
        lower.contains('teach') ||
        lower.contains('create a comprehensive')) {
      return _getMockLesson(prompt);
    } else if (lower.contains('interview') || lower.contains('answer for')) {
      return _getMockInterviewAnswer(prompt);
    } else if (lower.contains('code') ||
        lower.contains('dart') ||
        lower.contains('flutter') ||
        lower.contains('button')) {
      return 'Here is a custom Flutter implementation of a **Glassmorphic Card** widget:\n\n```dart\nimport \'package:flutter/material.dart\';\nimport \'dart:ui\';\n\nclass GlassCard extends StatelessWidget {\n  final Widget child;\n\n  const GlassCard({super.key, required this.child});\n\n  @override\n  Widget build(BuildContext context) {\n    return ClipRRect(\n      borderRadius: BorderRadius.circular(16),\n      child: BackdropFilter(\n        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),\n        child: Container(\n          padding: const EdgeInsets.all(16),\n          decoration: BoxDecoration(\n            color: Colors.white.withValues(alpha: 0.08),\n            borderRadius: BorderRadius.circular(16),\n            border: Border.all(\n              color: Colors.white.withValues(alpha: 0.12),\n              width: 1.5,\n            ),\n          ),\n          child: child,\n        ),\n      ),\n    );\n  }\n}\n```';
    } else if (lower.contains('search') ||
        lower.contains('binary') ||
        lower.contains('complexity')) {
      return 'A **Binary Search** is an efficient algorithm for finding an item from a sorted list.\n\n### Complexity Analysis\n\n| Case | Time | Space |\n| :--- | :--- | :--- |\n| **Best** | O(1) | O(1) |\n| **Average** | O(log n) | O(1) |\n| **Worst** | O(log n) | O(1) |\n\n```dart\nint binarySearch(List<int> list, int target) {\n  int min = 0;\n  int max = list.length - 1;\n  while (min <= max) {\n    int mid = min + ((max - min) >> 1);\n    if (list[mid] == target) return mid;\n    if (list[mid] < target) min = mid + 1;\n    else max = mid - 1;\n  }\n  return -1;\n}\n```';
    } else if (lower.contains('database') ||
        lower.contains('transaction') ||
        lower.contains('acid')) {
      return 'A **Database Transaction** is a sequence of operations performed as a single unit.\n\n**ACID Properties:**\n\n1. **Atomicity**: All-or-Nothing\n2. **Consistency**: Valid state transitions\n3. **Isolation**: Concurrent independence\n4. **Durability**: Committed = permanent';
    } else {
      return 'That is a fascinating query! Here is a structured response:\n\n### Explanation\nYou queried: *"${prompt.length > 100 ? '${prompt.substring(0, 100)}...' : prompt}"*.\n\n### Key Takeaways\n- Focus on modular implementation\n- Optimize recursive processes where possible\n- Use cached responses for low-network situations\n\nLet me know if you would like me to write a custom Dart code module or quiz questions for this topic!';
    }
  }

  static String _getMockTranslation(String prompt) {
    if (prompt.toLowerCase().contains('hindi')) {
      return 'यह एक AI-जनित अनुवाद का उदाहरण है। वास्तविक अनुवाद के लिए, कृपया अपनी Gemini API कुंजी कॉन्फ़िगर करें।';
    } else if (prompt.toLowerCase().contains('spanish')) {
      return 'Esta es una traducción de ejemplo generada por IA. Para traducciones reales, configure su clave de API de Gemini.';
    } else if (prompt.toLowerCase().contains('french')) {
      return 'Ceci est un exemple de traduction générée par l\'IA. Pour de vraies traductions, veuillez configurer votre clé API Gemini.';
    } else if (prompt.toLowerCase().contains('german')) {
      return 'Dies ist ein KI-generiertes Übersetzungsbeispiel. Für echte Übersetzungen konfigurieren Sie bitte Ihren Gemini-API-Schlüssel.';
    } else if (prompt.toLowerCase().contains('japanese')) {
      return 'これはAIが生成した翻訳の例です。実際の翻訳には、Gemini APIキーを設定してください。';
    }
    return 'This is an AI-generated mock translation. Configure your Gemini API key for real translations.';
  }

  static String _getMockResumeContent(String prompt) {
    if (prompt.toLowerCase().contains('education')) {
      return '**Bachelor of Technology in Computer Science & Engineering**\nXYZ Institute of Technology — 2021 - 2025\n\n- CGPA: 8.5/10\n- Relevant Coursework: Data Structures, Algorithms, Database Systems, Software Engineering, Machine Learning\n- Dean\'s List: Fall 2023, Spring 2024';
    } else if (prompt.toLowerCase().contains('experience')) {
      return '**Software Engineering Intern** — TechCorp Inc.\n*June 2024 – August 2024*\n\n- Developed and deployed 3 RESTful microservices using Node.js and Express, reducing API response time by 40%\n- Implemented CI/CD pipelines with GitHub Actions, decreasing deployment time from 2 hours to 15 minutes\n- Collaborated with a cross-functional team of 8 to deliver an internal dashboard serving 500+ daily users\n\n**Flutter Developer Intern** — StartupXYZ\n*January 2024 – April 2024*\n\n- Built a cross-platform mobile app with Flutter and Riverpod, achieving 98% crash-free rate\n- Integrated Firebase Authentication and Firestore, supporting 1000+ concurrent users\n- Reduced app load time by 35% through lazy loading and image caching optimization';
    } else if (prompt.toLowerCase().contains('skills')) {
      return '**Languages:** Dart, Python, Java, JavaScript, TypeScript, C++, SQL\n\n**Frameworks:** Flutter, React, Node.js, Express.js, Django, Spring Boot\n\n**Tools:** Git, Docker, Firebase, Figma, Postman, VS Code, Android Studio\n\n**Databases:** PostgreSQL, MongoDB, Firebase Firestore, SQLite, Redis\n\n**Cloud:** AWS (EC2, S3, Lambda), Google Cloud Platform, Vercel';
    } else if (prompt.toLowerCase().contains('project')) {
      return '**Syllago AI — All-in-One AI Learning Platform**\n*Flutter, Riverpod, Gemini API, Material 3* | [GitHub]()\n\n- Built a feature-rich mobile app with 8+ AI-powered modules including chat, code analysis, translation, and resume building\n- Implemented glassmorphic UI design system with dark/light themes, achieving 4.8★ user satisfaction rating\n- Integrated Google Gemini API for real-time AI responses with graceful offline fallback\n\n**DevConnect — Developer Social Network**\n*React, Node.js, MongoDB, Socket.io* | [GitHub]()\n\n- Developed a real-time social platform for developers with posts, comments, and live code collaboration\n- Implemented WebSocket-based live coding rooms supporting up to 10 concurrent editors\n- Deployed on AWS with auto-scaling, handling 5000+ daily active users with 99.9% uptime';
    }
    return 'AI-generated resume content. Configure your Gemini API key for personalized suggestions.';
  }

  static String _getMockCodeAnalysis(String prompt) {
    if (prompt.toLowerCase().contains('explain')) {
      return '## Code Explanation\n\nThis code implements the following logic:\n\n### Overview\nThe code defines a structured approach to solving the given problem. Let me break it down:\n\n1. **Input Handling**: The function accepts parameters and validates them\n2. **Core Logic**: The main algorithm processes the data\n3. **Output**: Returns the computed result\n\n### Key Observations\n- Time Complexity: **O(n)** where n is the input size\n- Space Complexity: **O(1)** constant extra space\n- The implementation follows clean code principles\n\n> 💡 **Tip**: Consider adding error handling for edge cases like empty inputs or null values.';
    } else if (prompt.toLowerCase().contains('debug')) {
      return '## Bug Analysis\n\n### Issues Found:\n\n1. **Potential null pointer** on line 3 — add null check before accessing properties\n2. **Off-by-one error** in the loop condition — use `<=` instead of `<`\n3. **Missing return statement** in the else branch\n\n### Fixed Version:\n```dart\n// Fixed implementation with proper error handling\n// Added null checks and corrected loop bounds\n```\n\n> ⚠️ Always test with edge cases: empty lists, single elements, and maximum values.';
    } else if (prompt.toLowerCase().contains('optimize')) {
      return '## Optimization Suggestions\n\n### Current Complexity: O(n²)\n### Optimized Complexity: O(n log n)\n\n**Changes Made:**\n1. Replaced nested loop with a HashMap for O(1) lookups\n2. Used early termination to skip unnecessary iterations\n3. Added memoization for repeated computations\n\n### Performance Improvement\n| Metric | Before | After |\n|--------|--------|-------|\n| Time | O(n²) | O(n log n) |\n| Space | O(1) | O(n) |\n| 10K items | 2.3s | 0.04s |';
    }
    return '## Analysis Complete\n\nThe code has been analyzed successfully. Here are the key findings:\n\n- **Structure**: Well-organized with clear separation of concerns\n- **Readability**: Good variable naming and commenting\n- **Performance**: Efficient for the given use case\n\n> Configure your Gemini API key for detailed, personalized analysis.';
  }

  static String _getMockLesson(String prompt) {
    return '# Introduction to the Topic\n\nWelcome to this AI-generated lesson! Let\'s explore the key concepts.\n\n## 1. Fundamentals\n\nEvery topic starts with understanding the basics. The core principles include:\n\n- **Abstraction**: Simplifying complex systems by modeling relevant features\n- **Decomposition**: Breaking down problems into smaller, manageable parts\n- **Pattern Recognition**: Identifying similarities and trends\n\n## 2. Implementation\n\nHere\'s a practical example in Dart:\n\n```dart\nvoid main() {\n  // Example implementation\n  final result = processData([1, 2, 3, 4, 5]);\n  print(\'Result: \$result\');\n}\n\nint processData(List<int> data) {\n  return data.fold(0, (sum, item) => sum + item);\n}\n```\n\n## 3. Advanced Concepts\n\nOnce you master the basics, explore:\n\n- **Design Patterns**: Singleton, Factory, Observer\n- **Algorithm Optimization**: Dynamic Programming, Greedy\n- **System Design**: Scalability, Load Balancing\n\n## Summary\n\nKey takeaways from this lesson:\n1. Start with fundamentals before diving deep\n2. Practice with real code examples\n3. Apply concepts to projects for better retention\n\n> 📚 Complete the quiz to test your understanding!';
  }

  static String _getMockInterviewAnswer(String prompt) {
    return '## Model Answer\n\n### Key Points to Cover:\n\n1. **Start with a clear definition** — Show you understand the concept\n2. **Provide a real-world example** — Demonstrate practical understanding\n3. **Discuss trade-offs** — Show critical thinking\n4. **Mention best practices** — Demonstrate industry awareness\n\n### Sample Response:\n\n*"That\'s a great question. Let me break this down..."*\n\nThe concept involves understanding how different components interact in a system. In my previous project, I encountered this when...\n\n**Why This Answer Works:**\n- ✅ Structured with clear flow\n- ✅ Includes specific examples\n- ✅ Demonstrates depth of knowledge\n- ✅ Shows practical experience\n\n> 💡 **Pro Tip**: Practice speaking your answer out loud. Aim for 2-3 minutes for technical questions and 1-2 minutes for behavioral ones.';
  }
}
