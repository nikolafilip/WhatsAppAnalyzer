import Foundation

class ExportService {
    // Placeholder implementation
    func exportToJSON(data: Any) throws -> Data {
        return try JSONSerialization.data(withJSONObject: data, options: .prettyPrinted)
    }
}