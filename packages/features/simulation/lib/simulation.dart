/// 生産シミュレーション(納期の調整・MRP の事前検証)。実装の入口(アプリだけが読み込む)。
library;

export 'src/simulation_gateway.dart'
    show
        GraphqlSimulationGateway,
        ISimulationGateway,
        CustomerOption,
        QuotationRow,
        SavedRun,
        SampleSimulationGateway,
        demoSimulationCustomers,
        demoSimulationSnapshot,
        simulationCanManageProvider,
        simulationGatewayProvider;
export 'src/simulation_module.dart' show SimulationModule, simulationFeature;
export 'src/simulation_view_model.dart'
    show
        CandidateInput,
        MrpPreviewSummary,
        SimulationInputError,
        SimulationInputException,
        SimulationViewModel;
