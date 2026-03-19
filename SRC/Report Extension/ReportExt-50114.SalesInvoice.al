reportextension 50114 "Sales Invoice Ext" extends "Standard Sales - Invoice"
{
    dataset
    {
        add(Header)
        {
            column(ExchangeRateLbl; ExchangeRateLbl)
            {

            }
            column(ExchangeRate; ExchangeRate)
            {
                DecimalPlaces = 2 : 6;
            }
            column(AdvancePaymentLbl; AdvancePaymentLbl)
            {

            }
            column(AdvancePayment; AdvancePayment)
            {
                DecimalPlaces = 2 : 2;
            }
            column(TotalDue; TotalDue)
            {
                DecimalPlaces = 2 : 2;
            }
            column(TotalDueLbl; TotalDueLbl)
            {

            }

            column(Currency_Code; "Currency Code")
            {

            }
            column(LYC_Code; LYC_Code)
            {

            }
            column(FYC_Code; FYC_Code)
            {

            }
        }
        modify(Header)
        {


            trigger OnAfterAfterGetRecord()
            var
                ExcRateRec: Record "Currency Exchange Rate";
                Currency: Code[20];
                ExcRate: Decimal;
            begin
                Clear(Currency);
                AdvancePayment := 0;
                Currency := Header."Currency Code";
                if Currency <> '' then
                    ExcRate := ExcRateRec.ExchangeRate(Header."Posting Date", Currency)
                else
                    ExcRate := 1;
                ExchangeRate := 1 / ExcRate;

                if "Currency Code" = '' then
                    FYC_Code := LYC_Code
                else
                    FYC_Code := "Currency Code";


                CheckInvoiceLines(Header."No.");
            end;

            trigger OnAfterPreDataItem()
            var
                GenLedSetup: Record "General Ledger Setup";
            begin
                GenLedSetup.FindFirst();
                LYC_Code := GenLedSetup."LCY Code";


            end;
        }
        modify(Line)
        {

            trigger OnAfterAfterGetRecord()
            begin
                case Line.Type of
                    Line.Type::" ":
                        begin
                            if PrintExtTxt then begin
                                if ListOfExtTxt.Contains(Line.Description) then
                                    PrintLine := true
                                else
                                    PrintLine := false
                            end
                            else
                                PrintLine := false;
                        end;
                    Line.Type::Item:
                        begin
                            if DICT_NonZeroItemLines.ContainsKey(Line."Line No.") then begin
                                PrintLine := true;
                                GetExtendedText(Line."No.");
                            end
                            else
                                PrintLine := false;
                        end;
                    Line.Type::"Charge (Item)", Line.Type::"Fixed Asset", Line.Type::Resource:
                        begin
                            if Line.Quantity > 0 then
                                PrintLine := true
                            else
                                PrintLine := false;
                        end;
                    Line.Type::"G/L Account":
                        begin
                            if Line.Quantity = -1 then begin
                                TotalSubTotal := TotalSubTotal - "Line Amount";
                                TotalAmountInclVAT := TotalAmountInclVAT - "Amount Including VAT";
                                AdvancePayment := AdvancePayment + "Amount Including VAT";
                                TotalAmountVAT := TotalAmountVAT - ("Amount Including VAT" - Amount);
                                // TotalAmountInclVAT := TotalAmountInclVAT - Line."Amount Including VAT";
                                // AdvancePaymentExcVAT := AdvancePaymentExcVAT + Line."Line Amount";
                                PrintLine := false;
                            end
                            else
                                PrintLine := true;
                        end;
                end;
                if not PrintLine then
                    CurrReport.Skip()
            end;

            /*
               TransHeaderAmount += PrevLineAmount;
                PrevLineAmount := "Line Amount";
                TotalSubTotal += "Line Amount";
                TotalInvDiscAmount -= "Inv. Discount Amount";
                TotalAmount += Amount;
                TotalAmountVAT += "Amount Including VAT" - Amount;
                TotalAmountInclVAT += "Amount Including VAT";
                TotalPaymentDiscOnVAT += -("Line Amount" - "Inv. Discount Amount" - "Amount Including VAT")*/

            trigger OnAfterPostDataItem()
            begin
                // TotalSubTotal := TotalSubTotal - AdvancePaymentExcVAT;
                // TotalAmountInclVAT := TotalAmountInclVAT - AdvancePayment;
                // TotalIncVAT := TotalSubTotal + TotalAmountVAT;
                TotalDue := TotalSubTotal + TotalAmountVAT + AdvancePayment + TotalInvDiscAmount;
            end;
        }

    }



    requestpage
    {
        layout
        {
            addafter(HideLinesWithZeroQuantityControl)
            {
                field(PrintExtTxt; PrintExtTxt)
                {
                    ApplicationArea = All;
                    Caption = 'Show Items With Extended Text';
                }
            }
            modify(HideLinesWithZeroQuantityControl)
            {
                Visible = false;
            }
        }

    }

    rendering
    {
        layout(SH_SalesInvLYUpdated)
        {
            Type = RDLC;
            Caption = 'Sales Invoice Layout Updated - Shaligram';
            LayoutFile = 'SRC\Report Layout\NLT - Trading\Sales-Invoice-1306-000008-TRADE.rdl';
        }
    }
    trigger OnPreReport()
    begin
        HideLinesWithZeroQuantity := false;
    end;

    var
        ExchangeRate: Decimal;
        ExchangeRateLbl: Label 'Exchange Rate';
        AdvancePayment: Decimal;
        AdvancePaymentExcVAT: Decimal;
        TotalDue: Decimal;
        AdvancePaymentLbl: Label 'Advance Payment';
        TotalDueLbl: Label 'Balance Due';
        LYC_Code: Code[10];
        FYC_Code: Code[10];


        //Print Extended Text
        PrintLine: Boolean;
        TempHideLine: Boolean;
        ItemNo: Code[20];
        DICT_NonZeroItemLines: Dictionary of [Integer, Code[20]];
        ListOfItem: List of [Code[20]];
        ListOfExtTxt: List of [Text[100]];
        TempExtText: Record "Extended Text Line" temporary;
        PrintExtTxt: Boolean;


    local procedure CheckInvoiceLines(HeaderNo: Code[20])
    var
        SIL: Record "Sales Invoice Line";
    begin
        Clear(SIL);
        Clear(DICT_NonZeroItemLines);
        SIL.SetRange(Type, SIL.Type::Item);
        SIL.SetRange("Document No.", Format(HeaderNo));
        SIL.SetFilter(Quantity, '<>0');
        if SIL.FindSet() then
            repeat
                DICT_NonZeroItemLines.Add(SIL."Line No.", SIL."No.");
                if not ListOfItem.Contains(SIL."No.") then begin
                    ListOfItem.Add(SIL."No.");
                end;
            until SIL.Next() = 0;
    end;

    local procedure GetExtendedText(ItemNo: Code[20])
    var
        ExtTextLine: Record "Extended Text Line";
    begin
        Clear(ListOfExtTxt);
        ExtTextLine.SetRange("Table Name", ExtTextLine."Table Name"::Item);
        ExtTextLine.SetRange("No.", Format(ItemNo));
        // ExtTextLine.SetFilter("No.", ItemNo);
        if ExtTextLine.FindSet() then
            repeat
                if not ListOfExtTxt.Contains(ExtTextLine.Text) then
                    ListOfExtTxt.Add(ExtTextLine.Text);
            until ExtTextLine.Next() = 0;
    end;

}