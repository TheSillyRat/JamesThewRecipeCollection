using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace JamesThewAPI.Migrations
{
    /// <inheritdoc />
    public partial class AddPayPalPaymentFields : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTime>(
                name: "PaidAt",
                table: "PaymentTransactions",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "PayPalCaptureId",
                table: "PaymentTransactions",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "PayPalOrderId",
                table: "PaymentTransactions",
                type: "nvarchar(450)",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_PaymentTransactions_PayPalOrderId",
                table: "PaymentTransactions",
                column: "PayPalOrderId",
                unique: true,
                filter: "[PayPalOrderId] IS NOT NULL");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_PaymentTransactions_PayPalOrderId",
                table: "PaymentTransactions");

            migrationBuilder.DropColumn(
                name: "PaidAt",
                table: "PaymentTransactions");

            migrationBuilder.DropColumn(
                name: "PayPalCaptureId",
                table: "PaymentTransactions");

            migrationBuilder.DropColumn(
                name: "PayPalOrderId",
                table: "PaymentTransactions");
        }
    }
}
