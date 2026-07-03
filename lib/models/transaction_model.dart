class TransactionModel {
  final String id;
  final double amount;
  final String title; 
  final DateTime timestamp;
  final String toId; // Maps to 'receiver_id' in PostgreSQL
  final String issueId; // Maps to 'issue_id' in PostgreSQL
  final String type; // 'payout', 'deduction', 'refund'

  TransactionModel({
    required this.id,
    required this.amount,
    required this.title,
    required this.timestamp,
    required this.toId,
    required this.issueId,
    required this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_amount': amount, // Mapped to Supabase naming
      // 'title': title, // Note: We didn't add 'title' to the SQL table, you can add it later if needed!
      'created_at': timestamp.toIso8601String(), // Standard String format for Postgres
      'receiver_id': toId, // Mapped to Supabase naming
      'issue_id': issueId, // Mapped to Supabase naming
      'type': type,
    };
  }

  // Swapped from Firestore's DocumentSnapshot to a standard JSON Map
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] ?? '',
      amount: (map['transaction_amount'] ?? map['amount'] ?? 0.0).toDouble(),
      title: map['title'] ?? 'System Transaction',
      // Parses the Supabase time string safely into a Dart DateTime
      timestamp: map['created_at'] != null 
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now() 
          : DateTime.now(),
      toId: map['receiver_id'] ?? map['toId'] ?? '',
      issueId: map['issue_id'] ?? map['issueId'] ?? '',
      type: map['type'] ?? 'payout',
    );
  }
}