import 'package:flutter/material.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Schedule'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Schedule',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
            SizedBox(height: 20),
            
            // Monday
            _buildDaySchedule('Monday', '9:00 AM - Math Class\n2:00 PM - Study Session\n4:30 PM - Project Work'),
            
            SizedBox(height: 16),
            
            // Tuesday
            _buildDaySchedule('Tuesday', '10:00 AM - Physics Lab\n1:00 PM - Group Study\n3:30 PM - Coding Practice'),
            
            SizedBox(height: 16),
            
            // Wednesday
            _buildDaySchedule('Wednesday', '9:30 AM - English Class\n11:00 AM - Library Time\n6:00 PM - Sports'),
            
            SizedBox(height: 16),
            
            // Thursday
            _buildDaySchedule('Thursday', '8:00 AM - Morning Study\n2:00 PM - Chemistry\n5:00 PM - Break'),
            
            SizedBox(height: 16),
            
            // Friday
            _buildDaySchedule('Friday', '10:00 AM - Math Tutorial\n1:00 PM - Lunch Break\n3:00 PM - Free Time'),
          ],
        ),
      ),
    );
  }

  Widget _buildDaySchedule(String day, String schedule) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            day,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            schedule,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}