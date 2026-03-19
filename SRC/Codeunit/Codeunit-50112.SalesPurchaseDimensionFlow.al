// /*
//     This codeunit handles the automatic flow of dimensions from Sales Orders to related documents.
//     It uses event subscribers to ensure dimensions are consistently inherited when documents are created from a Sales Order.
// */


// codeunit 50112 "Sales/Purchase Dimension Flow"
// {
//     Permissions = tabledata "Dimension Set Entry" = RIMD;


//     // Triggered when creating a Purchase Order from a Sales Order.
//     // Automatically sets dimensions on the Purchase Order header and its lines.
//     [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch. Doc. From Sales Doc.", OnCreatePurchaseOrderOnAfterPurchaseHeaderSetFilters, '', false, false)]
//     local procedure OnCreatePurchaseOrderOnAfterPurchaseHeaderSetFilters(var PurchaseHeader: Record "Purchase Header"; SalesHeader: Record "Sales Header")
//     var
//         PurchaseDimensionSetId: Integer;
//         SalesDimensionSetId: Integer;
//         PurchaseLine: Record "Purchase Line";
//     begin
//         SalesDimensionSetId := SalesHeader."Dimension Set ID";
//         if PurchaseHeader.Count > 0 then
//             repeat
//                 PurchaseHeader.Validate("Dimension Set ID", SalesDimensionSetId);
//                 PurchaseHeader.Modify(false);
//                 Clear(PurchaseLine);
//                 PurchaseLine.SetRange("Document Type", PurchaseLine."Document Type"::Order);
//                 PurchaseLine.SetFilter("Document No.", PurchaseHeader."No.");
//                 if PurchaseLine.FindSet() then begin

//                     repeat
//                         PurchaseLine.Validate("Dimension Set ID", SalesDimensionSetId);
//                     until PurchaseLine.Next() = 0;
//                     PurchaseLine.Modify(false);
//                 end;

//             until PurchaseHeader.Next() = 0;
//     end;


//     // Triggered when creating a Purchase Invoice from a Sales Order.
//     // Automatically sets dimensions on the Purchase Order Header only.
//     [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch. Doc. From Sales Doc.", OnCreatePurchaseHeaderOnBeforeInsert, '', false, false)]
//     local procedure OnCreatePurchaseHeaderOnBeforeInsert(var PurchaseHeader: Record "Purchase Header"; SalesHeader: Record "Sales Header")
//     var
//         SalesDimensionSetId: Integer;
//     begin
//         SalesDimensionSetId := SalesHeader."Dimension Set ID";
//         if SalesDimensionSetId <> 0 then
//             PurchaseHeader.Validate("Dimension Set ID", SalesDimensionSetId);

//     end;

//     // Triggered when creating a Purchase Invoice from a Sales Order.
//     // Automatically sets dimensions on the Purchase Order Lines only.
//     [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch. Doc. From Sales Doc.", OnCopySalesLinesToPurchaseLinesOnBeforeInsert, '', false, false)]
//     local procedure OnCopySalesLinesToPurchaseLinesOnBeforeInsert(var PurchaseLine: Record "Purchase Line"; SalesLine: Record "Sales Line")
//     var
//         SalesDimensionSetId: Integer;
//     begin
//         SalesDimensionSetId := SalesLine."Dimension Set ID";
//         if SalesDimensionSetId <> 0 then
//             PurchaseLine.Validate("Dimension Set ID", SalesDimensionSetId);
//     end;


//     // Triggered when the "Applies-to Doc. No." field is validated in the Payment Journal.
//     // Automatically applies the relevant dimensions to the General Journal Line.
//     [EventSubscriber(ObjectType::Table, Database::"Gen. Journal Line", OnAfterValidateAppliesToDocNo, '', false, false)]
//     local procedure OnAfterValidateAppliesToDocNo(var GenJnlLine: Record "Gen. Journal Line"; xGenJnlLine: Record "Gen. Journal Line"; CurrentFieldNo: Integer; var SuppressCommit: Boolean)
//     var
//         SalesInvoice: Record "Sales Invoice Header";
//         PurchaseInvocie: Record "Purch. Inv. Header";
//         DimensionSetId: Integer;
//     begin
//         if GenJnlLine."Applies-to Doc. No." = xGenJnlLine."Applies-to Doc. No." then
//             exit;

//         if GenJnlLine."Applies-to Doc. Type" <> GenJnlLine."Applies-to Doc. Type"::Invoice then
//             exit;

//         if GenJnlLine."Applies-to Doc. No." = '' then
//             GenJnlLine.Validate("Dimension Set ID", 0);

//         case GenJnlLine."Account Type" of
//             GenJnlLine."Account Type"::Customer:
//                 begin
//                     if SalesInvoice.Get(GenJnlLine."Applies-to Doc. No.") then
//                         DimensionSetId := SalesInvoice."Dimension Set ID";
//                 end;
//             GenJnlLine."Account Type"::Vendor:
//                 begin
//                     if PurchaseInvocie.Get(GenJnlLine."Applies-to Doc. No.") then
//                         DimensionSetId := PurchaseInvocie."Dimension Set ID";
//                 end;
//         end;

//         GenJnlLine.Validate("Dimension Set ID", DimensionSetId);
//         GenJnlLine.Modify();
//     end;
//     // Triggered when the "Applies-to Doc. No." field is selected via lookup in the Payment Journal.
//     // Automatically assigns the appropriate dimensions to the General Journal Line.
//     [EventSubscriber(ObjectType::Table, Database::"Gen. Journal Line", OnLookupAppliestoDocNoOnAfterSetJournalLineFieldsFromApplication, '', false, false)]
//     local procedure OnLookupAppliestoDocNoOnAfterSetJournalLineFieldsFromApplication(var GenJournalLine: Record "Gen. Journal Line")
//     var
//         SalesInvoice: Record "Sales Invoice Header";
//         PurchaseInvocie: Record "Purch. Inv. Header";
//         DimensionSetId: Integer;
//     begin
//         if GenJournalLine."Applies-to Doc. Type" <> GenJournalLine."Applies-to Doc. Type"::Invoice then
//             exit;

//         if GenJournalLine."Applies-to Doc. No." = '' then
//             GenJournalLine.Validate("Dimension Set ID", 0);

//         case GenJournalLine."Account Type" of
//             GenJournalLine."Account Type"::Customer:
//                 begin
//                     if SalesInvoice.Get(GenJournalLine."Applies-to Doc. No.") then
//                         DimensionSetId := SalesInvoice."Dimension Set ID";
//                 end;
//             GenJournalLine."Account Type"::Vendor:
//                 begin
//                     if PurchaseInvocie.Get(GenJournalLine."Applies-to Doc. No.") then
//                         DimensionSetId := PurchaseInvocie."Dimension Set ID";
//                 end;
//         end;
//         GenJournalLine.Validate("Dimension Set ID", DimensionSetId);
//         GenJournalLine.Modify();
//     end;
// }