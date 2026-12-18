// quotation_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/quotation_page/quotation_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(QuotationPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class QuotationPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransQuotationFilter', {
    'transQuotationId': FlatFilterPath([], 'transQuotationId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'stakeholderId': FlatFilterPath([], 'stakeholderId'),
    'quotedAt': FlatFilterPath([], 'quotedAt'),
    'validUntil': FlatFilterPath([], 'validUntil'),
    'submittedAt': FlatFilterPath([], 'submittedAt'),
    'ordered': FlatFilterPath([], 'ordered'),
    'transOrderId': FlatFilterPath([], 'transOrderId'),
    'lost': FlatFilterPath([], 'lost'),
    'parentTransQuotationId': FlatFilterPath([], 'parentTransQuotationId'),
    'transApprovalPatternId': FlatFilterPath([], 'transApprovalPatternId'),
    'staffId': FlatFilterPath([], 'staffId'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
