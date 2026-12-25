// order_detail_ledger_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/order_detail_ledger_page/order_detail_ledger_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(OrderDetailLedgerPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class OrderDetailLedgerPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransOrderDetailFilter', {
    'transOrderDetailId': FlatFilterPath([], 'transOrderDetailId'),
    'transOrderId': FlatFilterPath([], 'transOrderId'),
    'itemHistoryId': FlatFilterPath([], 'itemHistoryId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'quantity': FlatFilterPath([], 'quantity'),
    'unitPrice': FlatFilterPath([], 'unitPrice'),
    'priceAdjustment': FlatFilterPath([], 'priceAdjustment'),
    'fixedPrice': FlatFilterPath([], 'fixedPrice'),
    'deliveryDate': FlatFilterPath([], 'deliveryDate'),
    'deadline': FlatFilterPath([], 'deadline'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'cancelQuantity': FlatFilterPath([], 'cancelQuantity'),
    'stop': FlatFilterPath([], 'stop'),
    'customerProperty': FlatFilterPath([], 'customerProperty'),
    'balance||transOrderDetailId': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'transOrderDetailId'),
    'balance||remainingQuantity': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'remainingQuantity'),
    'balance||openQuantity': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'openQuantity'),
    'balance||cancelClosed': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'cancelClosed'),
    'balance||itemSearchText': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'itemSearchText'),
    'balance||shippedQuantity': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'shippedQuantity'),
    'balance||returnedQuantity': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'returnedQuantity'),
    'balance||replacementQuantity': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'replacementQuantity'),
    'balance||settlementAmount': FlatFilterPath([FilterStep('vOrderDetailBalanceByTransOrderDetailId')], 'settlementAmount'),
    'amount||transOrderDetailId': FlatFilterPath([FilterStep('vOrderDetailAmountByTransOrderDetailId')], 'transOrderDetailId'),
    'amount||currencySymbol': FlatFilterPath([FilterStep('vOrderDetailAmountByTransOrderDetailId')], 'currencySymbol'),
    'amount||amountBase': FlatFilterPath([FilterStep('vOrderDetailAmountByTransOrderDetailId')], 'amountBase'),
    'amount||provisional': FlatFilterPath([FilterStep('vOrderDetailAmountByTransOrderDetailId')], 'provisional'),
    'masterErrorCount': FlatFilterPath([], 'masterErrorCount'),
    'shipping_order_detail_count||transOrderDetailId': FlatFilterPath([FilterStep('vOrderDetailShippingOrderDetailCountByTransOrderDetailId')], 'transOrderDetailId'),
    'order_detail_risk_count||transOrderDetailId': FlatFilterPath([FilterStep('vOrderDetailOrderDetailRiskCountByTransOrderDetailId')], 'transOrderDetailId'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
    'update_user||historyId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'historyId'),
    'update_user||infoStaffId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'infoStaffId'),
    'update_user||infoCompanyId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'infoCompanyId'),
    'update_user||code': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'code'),
    'update_user||name||sharedAppellationsId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames')], 'sharedAppellationsId'),
    'update_user||name||sharedDictionaryBySharedDictionaryNameId||sharedDictionaryId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNameId')], 'sharedDictionaryId'),
    'update_user||name||sharedDictionaryBySharedDictionaryNameId||value||dictionaryValue': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNameId'), FilterStep.many('sharedDictionaryValuesBySharedDictionaryId', {'sharedLanguageCodeId': 'languageCodeId'})], 'dictionaryValue'),
    'update_user||name||sharedDictionaryBySharedDictionaryPronunciationId||sharedDictionaryId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryPronunciationId')], 'sharedDictionaryId'),
    'update_user||name||sharedDictionaryBySharedDictionaryPronunciationId||value||dictionaryValue': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryPronunciationId'), FilterStep.many('sharedDictionaryValuesBySharedDictionaryId', {'sharedLanguageCodeId': 'languageCodeId'})], 'dictionaryValue'),
    'update_user||name||sharedDictionaryBySharedDictionaryNicknameId||sharedDictionaryId': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNicknameId')], 'sharedDictionaryId'),
    'update_user||name||sharedDictionaryBySharedDictionaryNicknameId||value||dictionaryValue': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNicknameId'), FilterStep.many('sharedDictionaryValuesBySharedDictionaryId', {'sharedLanguageCodeId': 'languageCodeId'})], 'dictionaryValue'),
    'update_user||sex': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'sex'),
    'update_user||phone': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'phone'),
    'update_user||symbol': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'symbol'),
    'update_user||privatePhone': FlatFilterPath([FilterStep('historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId')], 'privatePhone'),
  });
}
