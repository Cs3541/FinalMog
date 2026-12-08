import 'package:flutter/material.dart';
import '../models/job_search_model.dart';
import '../presenters/job_search_presenter.dart';

class jobSearchScreen extends StatefulWidget {
  @override
  _jobSearchScreenState createState() => _jobSearchScreenState();
}

class _jobSearchScreenState extends State<jobSearchScreen> {
  final JobSearchModel _jobSearchModel = JobSearchModel();
  late JobSearchPresenter _jobSearchPresenter;

  @override
  void initState() {
    super.initState();
    _jobSearchPresenter = JobSearchPresenter(_jobSearchModel);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Job Search'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(labelText: 'Job Title'),
              onChanged: (value) {
                setState(() {
                  _jobSearchModel.jobTitle = value;
                });
              },
            ),
            TextField(
              decoration: InputDecoration(labelText: 'Location'),
              onChanged: (value) {
                setState(() {
                  _jobSearchModel.location = value;
                });
              },
            ),
            TextField(
              decoration: InputDecoration(labelText: 'Company'),
              onChanged: (value) {
                setState(() {
                  _jobSearchModel.company = value;
                });
              },
            ),
            TextField(
              decoration: InputDecoration(labelText: 'Job Type'),
              onChanged: (value) {
                setState(() {
                  _jobSearchModel.jobType = value;
                });
              },
            ),
            TextField(
              decoration: InputDecoration(labelText: 'Salary Range'),
              onChanged: (value) {
                setState(() {
                  _jobSearchModel.salaryRange = value;
                });
              },
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Handle job search logic here
                print('Searching for jobs with criteria: ${_jobSearchPresenter.toJson()}');
              },
              child: Text('Search Jobs'),
            ),
          ],
        ),
      ),
    );
  }
}