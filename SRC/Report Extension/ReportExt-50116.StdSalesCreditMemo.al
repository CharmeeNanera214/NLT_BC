reportextension 50116 "Std Sales Credit Memo Ext" extends "Standard Sales - Credit Memo"
{
    dataset
    {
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
                    Line.Type::"Charge (Item)", Line.Type::"Fixed Asset", Line.Type::Resource, Line.Type::"G/L Account":
                        begin
                            if Line.Quantity <> 0 then
                                PrintLine := true
                            else
                                PrintLine := false;
                        end;
                end;
                if not PrintLine then
                    CurrReport.Skip()
            end;
        }
        add(Header)
        {
            column(ExchangeRateLbl; ExchangeRateLbl)
            {

            }
            column(ExRate; ExchangeRate)
            {
                DecimalPlaces = 2 : 6;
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
            trigger OnAfterPreDataItem()
            var
                GenLedSetup: Record "General Ledger Setup";
            begin
                GenLedSetup.FindFirst();
                LYC_Code := GenLedSetup."LCY Code";
            end;

            trigger OnAfterAfterGetRecord()
            var
                ExcRateRec: Record "Currency Exchange Rate";
                Currency: Code[20];
                ExcRate: Decimal;
            begin
                Clear(Currency);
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


        }
    }
    requestpage
    {
        layout
        {
            addafter(DisplayShipmentInformation)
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
        layout("SH - Sale Cr. Memo LY Update")
        {
            Type = Word;
            Caption = 'Sales Credit Memo Layout Update - Shaligram';
            LayoutFile = 'SRC\Report Layout\StandardSales-CreditMemo.docx';
        }
        // layout(SalesCrMemo_RDLC)
        // {
        //     Type = RDLC;
        //     Caption = 'Sales Credit Memo RDLC Update - Shaligram';
        //     LayoutFile = 'SRC\Report Layout\NLT - MENA\Sales-Credit-Memo-1307-000001-MENA.rdl';
        // }
    }

    trigger OnPreReport()
    begin
        HideLinesWithZeroQuantity := false;
    end;

    var
        LYC_Code: Code[10];
        ExchangeRateLbl: Label 'Exchange Rate';
        ExchangeRate: Decimal;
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
        SCML: Record "Sales Cr.Memo Line";
    begin
        Clear(SCML);
        Clear(DICT_NonZeroItemLines);
        SCML.SetRange(Type, SCML.Type::Item);
        SCML.SetRange("Document No.", Format(HeaderNo));
        SCML.SetFilter(Quantity, '<>0');
        if SCML.FindSet() then
            repeat
                DICT_NonZeroItemLines.Add(SCML."Line No.", SCML."No.");
                if not ListOfItem.Contains(SCML."No.") then begin
                    ListOfItem.Add(SCML."No.");
                end;
            until SCML.Next() = 0;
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