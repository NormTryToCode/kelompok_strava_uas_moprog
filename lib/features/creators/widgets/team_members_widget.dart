import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class TeamMemberWidget extends StatelessWidget {
  const TeamMemberWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return DataTable(
      decoration: BoxDecoration(color: Styles.primaryDark),
      dataTextStyle: const TextStyle(
        color: Colors.white,      
      ),
      columns: const [
        DataColumn(label: Text('Nama')),
        DataColumn(label: Text('NIM')),
      ],
      rows: const [
        DataRow(
          cells: [
            DataCell(Text('Louise William')),
            DataCell(Text('535250003')),
          ],
        ),
        DataRow(
          cells: [
            DataCell(Text('Michael Respati Sanjaya Ho')),
            DataCell(Text('535250008')),
          ],
        ),
        DataRow(
          cells: [
            DataCell(Text('Willson Putra Hadinata')),
            DataCell(Text('535250013')),
          ],
        ),
        DataRow(
          cells: [
            DataCell(Text('Angga Johanes Thesman')),
            DataCell(Text('535250016')),
          ],
        ),
        DataRow(
          cells: [DataCell(Text('Chandra')), DataCell(Text('535250019'))],
        ),
        DataRow(
          cells: [
            DataCell(Text('Christoper Julian Wijaya')),
            DataCell(Text('535250030')),
          ],
        ),
      ],
    );
  }
}
