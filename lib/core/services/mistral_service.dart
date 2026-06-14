import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../../data/models/expense_model.dart';

class MistralReceiptData {
  final String? merchantName;
  final DateTime? date;
  final double? amount;
  final String? category;

  const MistralReceiptData({
    this.merchantName,
    this.date,
    this.amount,
    this.category,
  });
}

class MistralService {
  static const _baseUrl = 'https://api.mistral.ai/v1';
  static const _visionModel = 'pixtral-12b-2409';
  static const _textModel = 'mistral-large-latest';

  final Dio _dio;

  MistralService(String apiKey)
      : _dio = Dio(
          BaseOptions(
            baseUrl: _baseUrl,
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 60),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
          ),
        );

  Future<MistralReceiptData> extractReceiptData(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);
    final mimeType = _getMimeType(imageFile.path);

    final response = await _dio.post(
      '/chat/completions',
      data: {
        'model': _visionModel,
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'text',
                'text':
                    'Analyze this receipt image and extract data. Return ONLY valid JSON (no markdown, no code blocks):\n{"merchant_name":"store name","date":"YYYY-MM-DD","amount":0.00,"category":"Food"}\nFor category use only: Food, Shopping, Travel, Utilities, Entertainment, Others.\nIf a field cannot be determined, use null.',
              },
              {
                'type': 'image_url',
                'image_url': {'url': 'data:$mimeType;base64,$base64Image'},
              },
            ],
          }
        ],
        'max_tokens': 256,
        'temperature': 0.1,
      },
    );

    final content = response.data['choices'][0]['message']['content'] as String;
    return _parseReceiptResponse(content);
  }

  Future<String> generateSpendingInsights(List<ExpenseModel> expenses) async {
    if (expenses.isEmpty) {
      return 'No expenses found to analyze. Start adding your expenses to get personalized spending insights.';
    }

    final expenseText = expenses.map((e) {
      final sub = e.subcategoryName != null ? ' / ${e.subcategoryName}' : '';
      final habit = ' [${e.habitType.label}]';
      return '${e.date.toIso8601String().substring(0, 10)}: ${e.categoryName}$sub$habit - \$${e.amount.toStringAsFixed(2)} at ${e.merchantName}${e.notes != null ? ' (${e.notes})' : ''}';
    }).join('\n');

    final response = await _dio.post(
      '/chat/completions',
      data: {
        'model': _textModel,
        'messages': [
          {
            'role': 'user',
            'content':
                '''Analyze these personal expenses and write a concise, friendly spending report. Use clear section headers (##). Include:
1. **Total Spending** - grand total and timeframe
2. **Category Breakdown** - list each category with amount and percentage
3. **Top Expenses** - largest 3 individual purchases
4. **Spending Trends** - patterns you notice
5. **Recommendations** - at least 2 specific, actionable tips

Expenses:
$expenseText

Keep the tone conversational and encouraging. Be specific with numbers.''',
          }
        ],
        'max_tokens': 1024,
        'temperature': 0.7,
      },
    );

    return response.data['choices'][0]['message']['content'] as String;
  }

  MistralReceiptData _parseReceiptResponse(String content) {
    try {
      // Strip any markdown code blocks if present
      final cleaned = content
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      // Find JSON object in response
      final start = cleaned.indexOf('{');
      final end = cleaned.lastIndexOf('}');
      if (start == -1 || end == -1) return const MistralReceiptData();

      final jsonStr = cleaned.substring(start, end + 1);
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;

      DateTime? parsedDate;
      final rawDate = map['date'];
      if (rawDate != null && rawDate is String && rawDate.isNotEmpty) {
        parsedDate = DateTime.tryParse(rawDate);
      }

      double? parsedAmount;
      final rawAmount = map['amount'];
      if (rawAmount != null) {
        parsedAmount = (rawAmount as num?)?.toDouble();
      }

      return MistralReceiptData(
        merchantName: map['merchant_name'] as String?,
        date: parsedDate,
        amount: parsedAmount,
        category: map['category'] as String?,
      );
    } catch (_) {
      return const MistralReceiptData();
    }
  }

  String _getMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
