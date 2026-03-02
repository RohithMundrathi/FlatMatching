import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class GstInvoiceService {
  static Future<void> generateAndDisplayInvoice({
    required Map<String, dynamic> agentGst,
    required String tenantName,
    required String propertyInfo,
    required double amount,
    required DateTime date,
  }) async {
    final pdf = pw.Document();

    final NumberFormat currencyFormat = NumberFormat.currency(
      symbol: 'Rs. ',
      decimalDigits: 2,
      locale: 'en_IN',
    );

    final double gstRate = 18.0;
    final double baseAmount = amount / (1 + gstRate / 100);
    final double gstAmount = amount - baseAmount;
    final double cgst = gstAmount / 2;
    final double sgst = gstAmount / 2;

    final String invoiceNumber = "INV-${date.year}-${(1000 + date.millisecond % 9000).toString()}";

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          agentGst['company_name'] ?? 'COMPANY NAME',
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.indigo600,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          width: 200,
                          child: pw.Text(
                            agentGst['company_address'] ?? '',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text("GSTIN: ${agentGst['gst_number']}", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        pw.Text("State Code: ${agentGst['state_code']}", style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text("TAX INVOICE", style: pw.TextStyle(fontSize: 32, fontWeight: pw.FontWeight.normal, color: PdfColors.grey400)),
                        pw.SizedBox(height: 12),
                        pw.Text("Invoice #: $invoiceNumber", style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                        pw.Text("Date: ${DateFormat('dd/MM/yyyy').format(date)}", style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 48),

                // Bill To
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text("BILL TO", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey500)),
                        pw.SizedBox(height: 4),
                        pw.Text(tenantName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                        pw.Text("Property: $propertyInfo", style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.indigo50,
                        borderRadius: pw.BorderRadius.circular(8),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Text("TOTAL AMOUNT DUE", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo700)),
                          pw.SizedBox(height: 4),
                          pw.Text(currencyFormat.format(amount), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 48),

                // Table Header
                pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 2)),
                  ),
                  padding: const pw.EdgeInsets.symmetric(vertical: 8),
                  child: pw.Row(
                    children: [
                      pw.Expanded(child: pw.Text("DESCRIPTION", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                      pw.Container(width: 80, child: pw.Text("SAC", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                      pw.Container(width: 100, child: pw.Text("AMOUNT", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                    ],
                  ),
                ),

                // Table Item
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 16),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text("Real Estate Consultancy Services", style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 4),
                            pw.Text("Brokerage fee for property: $propertyInfo", style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                          ],
                        ),
                      ),
                      pw.Container(width: 80, child: pw.Text("997222", style: const pw.TextStyle(fontSize: 10))),
                      pw.Container(width: 100, child: pw.Text(currencyFormat.format(baseAmount), style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right)),
                    ],
                  ),
                ),
                pw.Divider(color: PdfColors.grey200),

                // Totals
                pw.SizedBox(height: 24),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Container(
                      width: 200,
                      child: pw.Column(
                        children: [
                          _buildTotalRow("Taxable Value", currencyFormat.format(baseAmount)),
                          pw.SizedBox(height: 4),
                          _buildTotalRow("CGST (9%)", currencyFormat.format(cgst)),
                          pw.SizedBox(height: 4),
                          _buildTotalRow("SGST (9%)", currencyFormat.format(sgst)),
                          pw.SizedBox(height: 12),
                          pw.Divider(color: PdfColors.black, thickness: 1.5),
                          pw.SizedBox(height: 4),
                          _buildTotalRow("GRAND TOTAL", currencyFormat.format(amount), isBold: true, fontSize: 16, color: PdfColors.indigo700),
                        ],
                      ),
                    ),
                  ],
                ),

                pw.Spacer(),

                // Footer
                pw.Divider(color: PdfColors.grey200),
                pw.SizedBox(height: 16),
                pw.Text("TERMS & CONDITIONS", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey500)),
                pw.SizedBox(height: 4),
                pw.Bullet(text: "Payment is due within 7 days.", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                pw.Bullet(text: "This is a computer generated invoice.", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                pw.SizedBox(height: 24),
                pw.Center(
                  child: pw.Text("Thank you for your business!", style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic, color: PdfColors.indigo600)),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Invoice_${tenantName.replaceAll(' ', '_')}.pdf',
    );
  }

  static pw.Widget _buildTotalRow(String label, String value, {bool isBold = false, double fontSize = 10, PdfColor color = PdfColors.black}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: isBold ? 10 : 9, color: PdfColors.grey600, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(value, style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }
}
