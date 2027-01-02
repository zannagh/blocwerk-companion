enum ProductModelPageState {
    case loading(slow: Bool)
    case shown(ProductModelMesh)
    case failed(ProductModelLoadError)
}
