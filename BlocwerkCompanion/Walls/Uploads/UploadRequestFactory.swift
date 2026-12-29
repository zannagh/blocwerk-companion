import Foundation

/// The request of an upload: POST to the target's route with the replay key in the query (so a retry is recognised
/// before its body is read), the multipart content type and the key's authorization.
enum UploadRequestFactory {
    static func make(for job: UploadJob, client: APIClient) async throws -> URLRequest {
        let path = "\(job.target.path)?clientRequestId=\(job.id.uuidString.lowercased())"
        var request = URLRequest(url: APIClient.url(for: path, on: client.baseURL))
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(job.boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        // A phone on a slow connection: the instance allows each upload 30 minutes.
        request.timeoutInterval = 30 * 60
        request.identifyApp()
        return try await client.authorizer.authorize(request)
    }
}
