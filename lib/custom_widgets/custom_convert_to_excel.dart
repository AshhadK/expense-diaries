// ignore_for_file: avoid_print

// import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';

class _MonthlyStatements {
  String date;
  String time;
  String name;
  String title;
  int amount;
  int balance;
  String type;
  _MonthlyStatements(
    this.date,
    this.time,
    this.name,
    this.title,
    this.amount,
    this.balance,
    this.type,
  );
}

class ImportData {
  Future<void> importData(List<Map<String, dynamic>> list) async {
    final Workbook workbook = Workbook();
    // DateTime currentDateTime = DateTime.now();
    String month = "July";
    // String date = DateFormat('dd-MM-yyyy').format(currentDateTime);

    // Create a worksheet for each month
    final Worksheet sheet = workbook.worksheets.addWithName(month);
    List<_MonthlyStatements> readings = await _getReadings(list);
    List<ExcelDataRow> dataRows = await _buildDataRows(readings);

    // Check if dataRows is not empty before importing
    if (dataRows.isNotEmpty) {
      // Import the list to the corresponding sheet.
      sheet.importData(
        dataRows,
        1,
        1,
      ); // Import data to the first row and column
    }

    // Save and launch the excel.
    // final List<int> bytes = workbook.saveAsStream();

    // Dispose the document.
    workbook.dispose();

    // Get the storage folder location using path_provider package.
    try {
      if (await _requestPermission(Permission.storage)) {
        // var downloadsPath = await AndroidPathProvider.downloadsPath;
        // final File file = File('$downloadsPath/Statements$date.xlsx');

        // await file.writeAsBytes(bytes, flush: true);
      }
    } catch (e) {
      print("Error writing file: $e");
    }
  }

  Future<bool> _requestPermission(Permission permission) async {
    if (await permission.isGranted) {
      return true;
    } else {
      var result = await permission.request();
      if (result == PermissionStatus.granted) {
        return true;
      } else {
        print("Permission denied: $result");
      }
    }
    return false;
  }

  Future<List<_MonthlyStatements>> _getReadings(
    List<Map<String, dynamic>> list,
  ) async {
    List<_MonthlyStatements> readings = [];
    try {
      for (var item in list) {
        _MonthlyStatements reading = _MonthlyStatements(
          item['date'],
          item['time'],
          item['name'],
          item['title'],
          item['amount'],
          item['balance'],
          item['type'],
        );
        readings.add(reading);
      }
    } catch (e) {
      print("Error fetching readings: $e");
    }
    return readings;
  }

  Future<List<ExcelDataRow>> _buildDataRows(
    List<_MonthlyStatements> readings,
  ) async {
    return readings.map<ExcelDataRow>((_MonthlyStatements dataRow) {
      return ExcelDataRow(
        cells: <ExcelDataCell>[
          ExcelDataCell(columnHeader: 'Date', value: dataRow.date),
          ExcelDataCell(columnHeader: 'Time', value: dataRow.time),
          ExcelDataCell(columnHeader: 'Name', value: dataRow.name),
          ExcelDataCell(columnHeader: 'Title', value: dataRow.title),
          ExcelDataCell(columnHeader: 'Amount', value: dataRow.amount),
          ExcelDataCell(
            columnHeader: dataRow.type == 'expense' ? 'Expense' : 'Balance',
            value: dataRow.balance,
          ),
          ExcelDataCell(columnHeader: 'Type', value: dataRow.type),
        ],
      );
    }).toList();
  }
}
