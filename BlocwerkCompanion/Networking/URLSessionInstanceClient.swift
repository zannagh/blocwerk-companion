import Foundation

struct URLSessionInstanceClient: InstanceClient {
    let baseURL: URL
    var authorizer: any RequestAuthorizing = AnonymousAuthorizer()
    var session: URLSession = .shared

    func request(path: String, method: String, body: Data?) -> URLRequest {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = method
        request.httpBody = body
        request.identifyApp()
        return request
    }

    func send(path: String, method: String, body: Data?) async throws -> (Data, URLResponse) {
        let prepared = request(path: path, method: method, body: body)
        let (data, response) = try await session.data(for: authorizer.authorize(prepared))
        if let http = response as? HTTPURLResponse {
            UpdateRequiredSignal.observe(status: http.statusCode, body: data)
        }
        return (data, response)
    }
}
