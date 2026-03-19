reportextension 50111 "Sales Shipment Ext" extends "Sales - Shipment"
{
    dataset
    {
        modify("Sales Shipment Header")
        {
            trigger OnAfterAfterGetRecord()
            begin
                CheckShipmentLines("Sales Shipment Header"."No.");
            end;
        }
        add("Sales Shipment Line")
        {
            column(Item_Reference_No_; "Item Reference No.")
            {

            }
        }
        modify("Sales Shipment Line")
        {
            trigger OnAfterAfterGetRecord()
            begin
                case "Sales Shipment Line".Type of
                    "Sales Shipment Line".Type::" ":
                        begin
                            if PrintExtTxt then begin
                                if ListOfExtTxt.Contains("Sales Shipment Line".Description) then
                                    PrintLine := true
                                else
                                    PrintLine := false
                            end
                            else
                                PrintLine := false;
                        end;
                    "Sales Shipment Line".Type::Item:
                        begin
                            if DICT_NonZeroItemLines.ContainsKey("Sales Shipment Line"."Line No.") then begin
                                PrintLine := true;
                                GetExtendedText("Sales Shipment Line"."No.");
                            end
                            else
                                PrintLine := false;
                        end;
                end;
                if not PrintLine then
                    CurrReport.Skip()
            end;
        }
    }

    requestpage
    {
        layout
        {
            addafter(DisplayAsmInfo)
            {
                field(PrintExtTxt; PrintExtTxt)
                {
                    ApplicationArea = All;
                    Caption = 'Show Items With Extended Text';
                }
            }
        }
    }
    rendering
    {
        layout(SH_SalesShipmentLYUpdated)
        {
            Caption = 'Sales Shipment Layout Updated - Shaligram';
            Type = RDLC;
            LayoutFile = 'SRC\Report Layout\NLT - Trading\Sales-Shipment-208-000006-TRADE.rdl';
        }
    }
    var
        CompanyID: Guid;
        PrintLine: Boolean;
        ItemNo: Code[20];
        DICT_NonZeroItemLines: Dictionary of [Integer, Code[20]];
        ListOfItem: List of [Code[20]];
        ListOfExtTxt: List of [Text[100]];
        TempExtText: Record "Extended Text Line" temporary;
        PrintExtTxt: Boolean;

    local procedure CheckShipmentLines(HeaderNo: Code[20])
    var
        SSL: Record "Sales Shipment Line";
    begin
        Clear(SSL);
        Clear(DICT_NonZeroItemLines);
        SSL.SetRange(Type, SSL.Type::Item);
        SSL.SetFilter("Document No.", HeaderNo);
        SSL.SetFilter(Quantity, '<>0');
        if SSL.FindSet() then
            repeat
                DICT_NonZeroItemLines.Add(SSL."Line No.", SSL."No.");
                if not ListOfItem.Contains(SSL."No.") then begin
                    ListOfItem.Add(SSL."No.");
                end;
            until SSL.Next() = 0;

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

/*ExtendedTextLine.SetFilter("No.", '@%1', 'LD42-C1 (RAL 1036)');
*/
