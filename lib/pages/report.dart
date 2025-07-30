import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// Report categories with their sub-categories
class ReportCategories {
  static const Map<String, List<String>> categories = {
    'It\'s spam': [
      'Commercial spam',
      'Harmful links',
      'Misleading information',
      'Repetitive content'
    ],
    'Nudity or sexual activity': [
      'Nudity or pornography',
      'Adult sexual exploitation',
      'Prostitution',
      'Threat to share private images',
      'Child nudity',
      'Child sexual exploitation'
    ],
    'Hate speech or symbols': [
      'Race or ethnicity',
      'Religion',
      'Sexual orientation',
      'Gender identity',
      'Disability',
      'National origin'
    ],
    'Violence or dangerous organisations': [
      'Physical violence',
      'Threats of violence',
      'Dangerous organisations',
      'Terrorism',
      'Organised crime'
    ],
    'Sale of illegal or regulated goods': [
      'Drugs',
      'Weapons',
      'Counterfeit goods',
      'Stolen items',
      'Illegal services'
    ],
    'Bullying or harassment': [
      'Personal attacks',
      'Stalking',
      'Doxxing',
      'Repeated unwanted contact',
      'Threats'
    ],
    'Intellectual property violation': [
      'Copyright infringement',
      'Trademark violation',
      'Patent infringement',
      'Trade secret theft'
    ],
    'False information': [
      'Medical misinformation',
      'Political misinformation',
      'Election interference',
      'Conspiracy theories',
      'Fake news'
    ],
    'Suicide, self-injury or eating disorders': [
      'Suicide content',
      'Self-harm',
      'Eating disorders',
      'Promotion of harmful behavior'
    ],
    'Drugs': [
      'Drug sales',
      'Drug promotion',
      'Drug use instructions',
      'Illegal substances'
    ],
    'I just don\'t like it': [
      'Personal preference',
      'Disagree with content',
      'Not relevant',
      'Other'
    ],
  };
}

// Local storage service for reports
class ReportLocalStorage {
  static const String _reportsKey = 'user_reports';
  
  // Save report to local storage
  static Future<void> saveReportLocally(Map<String, dynamic> reportData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('[LOCAL_STORAGE] User not authenticated, cannot save report');
        return;
      }
      
      String key = '${_reportsKey}_${user.uid}';
      print('[LOCAL_STORAGE] Using key: $key');
      
      List<String> existingReports = prefs.getStringList(key) ?? [];
      print('[LOCAL_STORAGE] Existing reports count: ${existingReports.length}');
      
      // Add timestamp for local tracking
      reportData['localTimestamp'] = DateTime.now().toIso8601String();
      reportData['localId'] = DateTime.now().millisecondsSinceEpoch.toString();
      
      String reportJson = jsonEncode(reportData);
      print('[LOCAL_STORAGE] Report JSON length: ${reportJson.length}');
      
      existingReports.add(reportJson);
      await prefs.setStringList(key, existingReports);
      
      print('[LOCAL_STORAGE] Report saved locally with ID: ${reportData['id']} and localId: ${reportData['localId']}');
      print('[LOCAL_STORAGE] Total reports in local storage: ${existingReports.length}');
      
      // Verify the save
      List<String> verifyReports = prefs.getStringList(key) ?? [];
      print('[LOCAL_STORAGE] Verification - reports in storage: ${verifyReports.length}');
    } catch (e) {
      print('[LOCAL_STORAGE] Error saving report locally: $e');
      print('[LOCAL_STORAGE] Error details: ${e.toString()}');
    }
  }
  
  // Get all reports from local storage
  static Future<List<Map<String, dynamic>>> getLocalReports() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return [];
      
      String key = '${_reportsKey}_${user.uid}';
      List<String> reportsJson = prefs.getStringList(key) ?? [];
      
      print('[LOCAL_STORAGE] Found ${reportsJson.length} reports in local storage');
      
      List<Map<String, dynamic>> reports = [];
      for (String json in reportsJson) {
        try {
          reports.add(Map<String, dynamic>.from(jsonDecode(json)));
        } catch (e) {
          print('[LOCAL_STORAGE] Error parsing report: $e');
        }
      }
      
      // Sort by timestamp (newest first)
      reports.sort((a, b) {
        DateTime aTime = DateTime.parse(a['localTimestamp'] ?? '');
        DateTime bTime = DateTime.parse(b['localTimestamp'] ?? '');
        return bTime.compareTo(aTime);
      });
      
      print('[LOCAL_STORAGE] Successfully parsed ${reports.length} reports');
      return reports;
    } catch (e) {
      print('[LOCAL_STORAGE] Error getting local reports: $e');
      return [];
    }
  }
  
  // Update report status locally
  static Future<void> updateReportStatus(String localId, String status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      
      String key = '${_reportsKey}_${user.uid}';
      List<String> reportsJson = prefs.getStringList(key) ?? [];
      
      for (int i = 0; i < reportsJson.length; i++) {
        Map<String, dynamic> report = Map<String, dynamic>.from(jsonDecode(reportsJson[i]));
        if (report['localId'] == localId) {
          report['status'] = status;
          report['lastUpdated'] = DateTime.now().toIso8601String();
          reportsJson[i] = jsonEncode(report);
          break;
        }
      }
      
      await prefs.setStringList(key, reportsJson);
      print('[LOCAL_STORAGE] Report status updated locally');
    } catch (e) {
      print('[LOCAL_STORAGE] Error updating report status: $e');
    }
  }
}

// Report service class for Firebase operations
// This service handles two types of reports:
// 1. Comment reports - stored in Reports/comment_reports/reports/
// 2. General reports - stored in Reports/general_reports/reports/
class ReportService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Submit comment report to comment_reports sub-collection
  static Future<void> submitCommentReport({
    required String reportedContent,
    required String reportedUserId,
    required String postId,
    required String commentId,
    required String mainCategory,
    required String subCategory,
  }) async {
    try {
      // Get current user
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Create report document
      final reportData = {
        'reportedContent': reportedContent,
        'reportedUserId': reportedUserId,
        'reporterUserId': currentUser.uid,
        'reporterName': currentUser.displayName ?? 'Anonymous',
        'reporterEmail': currentUser.email ?? '',
        'reportReason': {
          'mainCategory': mainCategory,
          'subCategory': subCategory,
        },
        'postId': postId,
        'commentId': commentId,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
        'reportType': 'comment',
      };

      // Save to comment_reports sub-collection and get the document ID
      DocumentReference docRef = await _firestore.collection('Reports').doc('comment_reports').collection('reports').add(reportData);
      
      // Create a copy of reportData for local storage (without FieldValue)
      Map<String, dynamic> localReportData = Map<String, dynamic>.from(reportData);
      localReportData['id'] = docRef.id;
      localReportData['timestamp'] = DateTime.now().toIso8601String(); // Convert FieldValue to string
      
      // Save to local storage with the Firebase document ID
      await ReportLocalStorage.saveReportLocally(localReportData);
      
      print('[REPORT_SERVICE] Comment report submitted successfully with ID: ${docRef.id}');
    } catch (e) {
      print('[REPORT_SERVICE] Error submitting comment report: $e');
      throw Exception('Failed to submit comment report: $e');
    }
  }

  // Submit general report to general_reports sub-collection
  static Future<void> submitGeneralReport({
    required String reportType,
    required String category,
    required String description,
    required String feature,
    List<Map<String, dynamic>>? mediaFiles,
  }) async {
    try {
      // Get current user
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Create report document
      final reportData = {
        'reportType': reportType,
        'category': category,
        'description': description,
        'feature': feature,
        'mediaFiles': mediaFiles ?? [],
        'reporterUserId': currentUser.uid,
        'reporterName': currentUser.displayName ?? 'Anonymous',
        'reporterEmail': currentUser.email ?? '',
        'screenName': 'Report Screen',
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
        'reportType': 'general',
      };

      // Save to general_reports sub-collection and get the document ID
      DocumentReference docRef = await _firestore.collection('Reports').doc('general_reports').collection('reports').add(reportData);
      
      // Create a copy of reportData for local storage (without FieldValue)
      Map<String, dynamic> localReportData = Map<String, dynamic>.from(reportData);
      localReportData['id'] = docRef.id;
      localReportData['timestamp'] = DateTime.now().toIso8601String(); // Convert FieldValue to string
      
      // Save to local storage with the Firebase document ID
      await ReportLocalStorage.saveReportLocally(localReportData);
      
      print('[REPORT_SERVICE] General report submitted successfully with ID: ${docRef.id}');
    } catch (e) {
      print('[REPORT_SERVICE] Error submitting general report: $e');
      throw Exception('Failed to submit general report: $e');
    }
  }

  // Fetch report status from Firebase (only when user requests it)
  static Future<String?> getReportStatus(String reportId, String reportType) async {
    try {
      String collectionPath = reportType == 'comment' 
          ? 'Reports/comment_reports/reports'
          : 'Reports/general_reports/reports';
      
      DocumentSnapshot doc = await _firestore.collection(collectionPath).doc(reportId).get();
      
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        return data?['status'] ?? 'unknown';
      }
      return null;
    } catch (e) {
      print('[REPORT_SERVICE] Error fetching report status: $e');
      return null;
    }
  }

  // Initialize sub-collections if they don't exist
  static Future<void> initializeReportCollections() async {
    try {
      // Create comment_reports document if it doesn't exist
      await _firestore.collection('Reports').doc('comment_reports').set({
        'createdAt': FieldValue.serverTimestamp(),
        'type': 'comment_reports_collection',
      }, SetOptions(merge: true));

      // Create general_reports document if it doesn't exist
      await _firestore.collection('Reports').doc('general_reports').set({
        'createdAt': FieldValue.serverTimestamp(),
        'type': 'general_reports_collection',
      }, SetOptions(merge: true));

      print('[REPORT_SERVICE] Report collections initialized successfully');
    } catch (e) {
      print('[REPORT_SERVICE] Error initializing report collections: $e');
    }
  }
}

void showReportBottomSheet(BuildContext context, {
  String? commentId,
  String? postId,
  String? reportedUserId,
  String? reportedContent,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.black,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (BuildContext context) {
      return DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return _ReportBottomSheet(
            commentId: commentId,
            postId: postId,
            reportedUserId: reportedUserId,
            reportedContent: reportedContent,
            scrollController: scrollController,
          );
        },
      );
    },
  );
}

class _ReportBottomSheet extends StatefulWidget {
  final String? commentId;
  final String? postId;
  final String? reportedUserId;
  final String? reportedContent;
  final ScrollController scrollController;

  const _ReportBottomSheet({
    required this.commentId,
    required this.postId,
    required this.reportedUserId,
    required this.reportedContent,
    required this.scrollController,
  });

  @override
  _ReportBottomSheetState createState() => _ReportBottomSheetState();
}

class _ReportBottomSheetState extends State<_ReportBottomSheet> {
  String? selectedMainCategory;
  String? selectedSubCategory;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          SizedBox(height: 20),
          
          // Header with back button if sub-category is selected
          Row(
            children: [
              if (selectedMainCategory != null)
                IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: _isSubmitting ? null : () {
                    setState(() {
                      selectedMainCategory = null;
                      selectedSubCategory = null;
                    });
                  },
                ),
              Expanded(
                child: Center(
                  child: Text(
                    'Report',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (selectedMainCategory != null)
                SizedBox(width: 48), // Balance the back button
            ],
          ),
          SizedBox(height: 20),
          
          // Main question
          Text(
            selectedMainCategory == null 
              ? 'Why are you reporting this comment?'
              : 'What type of ${selectedMainCategory!.toLowerCase()}?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 15),
          
          // Instructional text
          if (selectedMainCategory == null)
            Text(
              'Your report is anonymous, except if you\'re reporting an intellectual property infringement. If someone is in immediate danger, call the local emergency services - don\'t wait.',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 14,
                height: 1.4,
              ),
            ),
          SizedBox(height: 20),
          
          // Content list
          Expanded(
            child: _isSubmitting 
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Submitting report...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
                  controller: widget.scrollController,
                  children: selectedMainCategory == null
                    ? _buildMainCategories()
                    : _buildSubCategories(),
                ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMainCategories() {
    return ReportCategories.categories.keys.map((category) {
      return _buildReportOption(
        context,
        category,
        onTap: () {
          setState(() {
            selectedMainCategory = category;
          });
        },
      );
    }).toList();
  }

  List<Widget> _buildSubCategories() {
    if (selectedMainCategory == null) return [];
    
    final subCategories = ReportCategories.categories[selectedMainCategory!] ?? [];
    return subCategories.map((subCategory) {
      return _buildReportOption(
        context,
        subCategory,
        onTap: () => _submitReport(subCategory),
      );
    }).toList();
  }

  Widget _buildReportOption(BuildContext context, String text, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.grey[800]!,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[600],
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitReport(String subCategory) async {
    if (widget.reportedContent == null || 
        widget.reportedUserId == null || 
        widget.postId == null || 
        widget.commentId == null ||
        selectedMainCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: Missing required data for report'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

         try {
       await ReportService.submitCommentReport(
         reportedContent: widget.reportedContent!,
         reportedUserId: widget.reportedUserId!,
         postId: widget.postId!,
         commentId: widget.commentId!,
         mainCategory: selectedMainCategory!,
         subCategory: subCategory,
       );

      setState(() {
        selectedSubCategory = subCategory;
        _isSubmitting = false;
      });

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report submitted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit report: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// Screen to display user's past reports
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({Key? key}) : super(key: key);

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  List<Map<String, dynamic>> _reports = [];
  bool _isLoading = true;
  Map<String, bool> _refreshingStatus = {};

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _isLoading = true);
    try {
      final reports = await ReportLocalStorage.getLocalReports();
      setState(() {
        _reports = reports;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading reports: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _refreshReportStatus(String localId, String reportId, String reportType) async {
    setState(() => _refreshingStatus[localId] = true);
    
    try {
      final status = await ReportService.getReportStatus(reportId, reportType);
      if (status != null) {
        await ReportLocalStorage.updateReportStatus(localId, status);
        await _loadReports(); // Reload to show updated status
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error refreshing status: $e'), backgroundColor: Colors.orange),
      );
    } finally {
      setState(() => _refreshingStatus[localId] = false);
    }
  }

  String _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return '#FFA500'; // Orange
      case 'resolved':
        return '#4CAF50'; // Green
      case 'rejected':
        return '#F44336'; // Red
      case 'under_review':
        return '#2196F3'; // Blue
      default:
        return '#9E9E9E'; // Grey
    }
  }

  String _formatDate(String? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      DateTime date = DateTime.parse(timestamp);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  String _getReportTitle(Map<String, dynamic> report) {
    if (report['reportType'] == 'comment') {
      return 'Comment Report';
    } else {
      return report['reportType'] ?? 'General Report';
    }
  }

  String _getReportDescription(Map<String, dynamic> report) {
    if (report['reportType'] == 'comment') {
      return report['reportedContent'] ?? 'No content';
    } else {
      return report['description'] ?? 'No description';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('My Reports', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadReports,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
              ),
            )
          : _reports.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 64,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No reports yet',
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your submitted reports will appear here',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadReports,
                  color: Colors.orange,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _reports.length,
                    itemBuilder: (context, index) {
                      final report = _reports[index];
                      final localId = report['localId'] ?? '';
                      final reportId = report['id'] ?? '';
                      final reportType = report['reportType'] ?? '';
                      final status = report['status'] ?? 'pending';
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[800]!, width: 1),
                        ),
                        child: ExpansionTile(
                          title: Text(
                            _getReportTitle(report),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(report['localTimestamp']),
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Color(int.parse(_getStatusColor(status).replaceAll('#', '0xFF'))),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      status.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (reportId.isNotEmpty)
                                    GestureDetector(
                                      onTap: _refreshingStatus[localId] == true
                                          ? null
                                          : () => _refreshReportStatus(localId, reportId, reportType),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.blue,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (_refreshingStatus[localId] == true)
                                              const SizedBox(
                                                width: 12,
                                                height: 12,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                ),
                                              )
                                            else
                                              const Icon(
                                                Icons.refresh,
                                                color: Colors.white,
                                                size: 12,
                                              ),
                                            const SizedBox(width: 4),
                                            const Text(
                                              'Refresh',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Description:',
                                    style: TextStyle(
                                      color: Colors.grey[300],
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _getReportDescription(report),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (report['reportType'] == 'comment') ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      'Category: ${report['reportReason']?['mainCategory'] ?? 'Unknown'}',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (report['reportReason']?['subCategory'] != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Sub-category: ${report['reportReason']['subCategory']}',
                                        style: TextStyle(
                                          color: Colors.grey[400],
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ] else ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      'Category: ${report['category'] ?? 'Unknown'}',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Feature: ${report['feature'] ?? 'Unknown'}',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (report['mediaFiles'] != null && (report['mediaFiles'] as List).isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        'Media Files: ${(report['mediaFiles'] as List).length} file(s)',
                                        style: TextStyle(
                                          color: Colors.grey[400],
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class ReportFullScreen extends StatefulWidget {
  const ReportFullScreen({Key? key}) : super(key: key);

  @override
  State<ReportFullScreen> createState() => _ReportFullScreenState();
}

class _ReportFullScreenState extends State<ReportFullScreen> {
  String? selectedReportType;
  String? selectedCategory;
  String? selectedFeature;
  bool _isSubmitting = false;
  final TextEditingController _descriptionController = TextEditingController();
  final List<File> _selectedFiles = [];
  final List<String> _uploadedUrls = [];
  bool _isUploading = false;

  final List<String> reportTypes = [
    'User/Profile',
    'Post/Content',
    'Comment',
    'Audio Room',
    'Live Stream',
    'General App Issue',
    'Custom',
  ];

  final List<String> features = [
    'Home Screen',
    'Audio Room',
    'Live Stream',
    'Comments',
    'Profile',
    'Settings',
    'Search',
    'Library',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    // Initialize report collections when the screen loads
    ReportService.initializeReportCollections();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'mp4', 'mov', 'avi'],
        allowMultiple: true,
      );

      if (result != null) {
        setState(() {
          for (var file in result.files) {
            if (file.path != null) {
              _selectedFiles.add(File(file.path!));
            }
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking files: $e'), backgroundColor: Colors.red),
      );
    }
  }

    Future<void> _uploadFiles() async {
    if (_selectedFiles.isEmpty) return;

    setState(() => _isUploading = true);

    try {
      // Check if user is authenticated
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // For now, we'll skip Firebase Storage uploads due to permission issues
      // and store file information locally instead
      for (File file in _selectedFiles) {
        // Store file information without uploading to Firebase Storage
        String fileName = path.basename(file.path);
        String fileSize = '${(await file.length() / 1024).toStringAsFixed(1)} KB';
        
        _uploadedUrls.add('local://$fileName|$fileSize');
      }
      
      print('Files processed locally (Firebase Storage uploads disabled)');
    } catch (e) {
      print('File processing error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error processing files: ${e.toString()}'),
          backgroundColor: Colors.orange
        ),
      );
      // Clear uploaded URLs on error
      _uploadedUrls.clear();
    } finally {
      setState(() => _isUploading = false);
    }
  }

  String _getContentType(String filePath) {
    String extension = path.extension(filePath).toLowerCase();
    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.mp4':
        return 'video/mp4';
      case '.mov':
        return 'video/quicktime';
      case '.avi':
        return 'video/x-msvideo';
      default:
        return 'application/octet-stream';
    }
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  String _getCurrentScreenName() {
    // This is a simple implementation - you might want to pass this from the calling screen
    return 'Report Screen';
  }

  Future<void> _submitReport() async {
    if (selectedReportType == null || 
        selectedCategory == null || 
        selectedFeature == null ||
        _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

             // Process files locally (Firebase Storage uploads disabled)
       List<Map<String, dynamic>> mediaFiles = [];
       if (_selectedFiles.isNotEmpty) {
         try {
           await _uploadFiles();

           for (int i = 0; i < _selectedFiles.length && i < _uploadedUrls.length; i++) {
             String extension = path.extension(_selectedFiles[i].path).toLowerCase();
             String type = extension == '.mp4' || extension == '.mov' || extension == '.avi'
                 ? 'video' : 'image';

             mediaFiles.add({
               'type': type,
               'fileName': path.basename(_selectedFiles[i].path),
               'fileSize': _uploadedUrls[i].split('|')[1], // Extract file size
               'status': 'local_only', // Indicate this is stored locally
             });
           }
         } catch (uploadError) {
           print('File processing failed: $uploadError');
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               content: Text('Report submitted without file information due to processing error'),
               backgroundColor: Colors.orange,
             ),
           );
         }
       }

             await ReportService.submitGeneralReport(
         reportType: selectedReportType!,
         category: selectedCategory!,
         description: _descriptionController.text.trim(),
         feature: selectedFeature!,
         mediaFiles: mediaFiles,
       );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Report', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                             Row(
                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
                 children: [
                   const Text(
                     'Submit a Report',
                     style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                   ),
                   IconButton(
                     onPressed: () {
                       Navigator.of(context).push(
                         MaterialPageRoute(
                           builder: (context) => const MyReportsScreen(),
                         ),
                       );
                     },
                     icon: const Icon(Icons.history, color: Colors.white),
                     style: IconButton.styleFrom(
                       backgroundColor: Colors.orange,
                       shape: RoundedRectangleBorder(
                         borderRadius: BorderRadius.circular(8),
                       ),
                     ),
                   ),
                 ],
               ),
               const SizedBox(height: 20),

              // Report Type Dropdown
              const Text(
                'What would you like to report? *',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedReportType,
                    hint: const Text('Select report type', style: TextStyle(color: Colors.white54)),
                    dropdownColor: Colors.grey[900],
                    style: const TextStyle(color: Colors.white),
                    isExpanded: true,
                    items: reportTypes.map((String type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedReportType = newValue;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Category Selection
              const Text(
                'Category *',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedCategory,
                    hint: const Text('Select category', style: TextStyle(color: Colors.white54)),
                    dropdownColor: Colors.grey[900],
                    style: const TextStyle(color: Colors.white),
                    isExpanded: true,
                    items: ReportCategories.categories.keys.map((String category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedCategory = newValue;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Feature Selection
              const Text(
                'Where did you encounter this issue? *',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedFeature,
                    hint: const Text('Select feature', style: TextStyle(color: Colors.white54)),
                    dropdownColor: Colors.grey[900],
                    style: const TextStyle(color: Colors.white),
                    isExpanded: true,
                    items: features.map((String feature) {
                      return DropdownMenuItem<String>(
                        value: feature,
                        child: Text(feature),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedFeature = newValue;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Media Upload Section
              const Text(
                'Upload Media Files (Images/Videos)',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text(
                '(Files will be processed locally due to storage restrictions)',
                style: TextStyle(color: Colors.orange, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[700]!, width: 2, style: BorderStyle.solid),
                ),
                child: Column(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickFiles,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Select Files'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    if (_selectedFiles.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Selected Files:',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(_selectedFiles.length, (index) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[800],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                path.extension(_selectedFiles[index].path).toLowerCase() == '.mp4' ||
                                path.extension(_selectedFiles[index].path).toLowerCase() == '.mov' ||
                                path.extension(_selectedFiles[index].path).toLowerCase() == '.avi'
                                    ? Icons.video_file
                                    : Icons.image,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  path.basename(_selectedFiles[index].path),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _removeFile(index),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Description Box
              const Text(
                'Description *',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descriptionController,
                maxLines: 5,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Please describe the issue in detail...',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: Colors.grey[900],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.orange, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_isSubmitting || _isUploading) ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: (_isSubmitting || _isUploading)
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(_isUploading ? 'Processing Files...' : 'Submitting...'),
                          ],
                        )
                      : const Text(
                          'Submit Report',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 