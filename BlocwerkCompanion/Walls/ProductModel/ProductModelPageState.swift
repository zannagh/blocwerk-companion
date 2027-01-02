enum ProductModelPageState {
    case loading(slow: Bool)
    case shown(ProductModelRenderer)
    case failed(ProductModelLoadError)
}
