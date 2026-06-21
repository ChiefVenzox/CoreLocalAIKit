#!/usr/bin/env python3
"""
Train a small, fully on-device Swift-source category classifier and export it
to Core ML (.mlmodel).

Design
------
- Pipeline: DictVectorizer (token -> count) + multinomial LogisticRegression.
- Input to the Core ML model is a dictionary {token: count}, so the Swift side
  only has to tokenize identically (lowercase, runs of [a-z0-9_]) and pass the
  counts. Unknown tokens are ignored by the DictVectorizer, so no vocab file
  needs shipping separately.
- Labels match the app's existing category vocabulary (TextAnalyzer.category).

Everything is generated from a hand-written, license-clean corpus — no network,
no third-party data.
"""
import re
import warnings
warnings.filterwarnings("ignore")

from sklearn.feature_extraction import DictVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline
import coremltools as ct

TOKEN_RE = re.compile(r"[a-z0-9_]+")

def tokenize(text: str):
    return TOKEN_RE.findall(text.lower())

def counts(text: str):
    d = {}
    for t in tokenize(text):
        d[t] = d.get(t, 0.0) + 1.0
    return d

# ---------------------------------------------------------------------------
# Training corpus. Each entry is a realistic Swift snippet / note labelled with
# one of the app's categories. Kept compact but varied enough to learn signals.
# ---------------------------------------------------------------------------
CORPUS = [
    # SwiftUI View
    ("""import SwiftUI
struct ProfileView: View {
    var body: some View { VStack { Text("Hello") } }
}""", "SwiftUI View"),
    ("""struct CardView: View {
    @State private var expanded = false
    var body: some View {
        VStack(alignment: .leading) { Text(title).font(.headline) }
            .padding()
    }
}""", "SwiftUI View"),
    ("""import SwiftUI
struct SettingsScreen: View {
    var body: some View {
        Form { Toggle("Enabled", isOn: $flag); Button("Save") {} }
    }
}""", "SwiftUI View"),
    ("""struct RowView: View {
    let item: Item
    var body: some View { HStack { Image(systemName: "star"); Text(item.name) } }
}""", "SwiftUI View"),
    ("""import SwiftUI
struct GridScreen: View {
    var body: some View {
        ScrollView { LazyVGrid(columns: cols) { ForEach(data, id: \\.self) { Text($0) } } }
    }
}""", "SwiftUI View"),

    # Networking
    ("""import Foundation
func fetch() async throws -> Data {
    let url = URL(string: "https://api.example.com")!
    let (data, _) = try await URLSession.shared.data(from: url)
    return data
}""", "Networking"),
    ("""func load(_ request: URLRequest, completion: @escaping (Data?) -> Void) {
    URLSession.shared.dataTask(with: request) { data, response, error in
        completion(data)
    }.resume()
}""", "Networking"),
    ("""struct APIClient {
    func get(_ path: String) async throws -> Response {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "GET"
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(Response.self, from: data)
    }
}""", "Networking"),
    ("""func upload(_ body: Data) async throws {
    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.httpBody = body
    _ = try await URLSession.shared.data(for: request)
}""", "Networking"),

    # View Model / State
    ("""import Combine
final class ProfileViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var isLoading = false
}""", "View Model / State"),
    ("""@Observable
final class CounterModel {
    var count = 0
    func increment() { count += 1 }
}""", "View Model / State"),
    ("""final class ListViewModel: ObservableObject {
    @Published private(set) var items: [Item] = []
    func reload() { items = store.all() }
}""", "View Model / State"),
    ("""@Observable final class SessionState {
    var user: User?
    var isSignedIn: Bool { user != nil }
}""", "View Model / State"),

    # Concurrency
    ("""actor BankAccount {
    private var balance = 0
    func deposit(_ amount: Int) { balance += amount }
}""", "Concurrency"),
    ("""func process() async {
    await withTaskGroup(of: Int.self) { group in
        for i in items { group.addTask { await work(i) } }
    }
}""", "Concurrency"),
    ("""Task {
    let result = await loader.load()
    await MainActor.run { self.value = result }
}""", "Concurrency"),
    ("""actor Cache {
    private var storage: [String: Data] = [:]
    func value(for key: String) async -> Data? { storage[key] }
}""", "Concurrency"),
    ("""actor Counter {
    private var value = 0
    func increment() { value += 1 }
    func current() -> Int { value }
}""", "Concurrency"),
    ("""func loadAll() async {
    async let a = step1()
    async let b = step2()
    _ = await (a, b)
}""", "Concurrency"),
    ("""@MainActor final class Coordinator {
    func start() async { await viewModel.refresh() }
}""", "Concurrency"),
    ("""actor ResourcePool {
    private var available: [Resource] = []
    func acquire() async -> Resource? { available.popLast() }
}""", "Concurrency"),

    # Unit Tests
    ("""import Testing
@testable import App
struct MathTests {
    @Test func adds() { #expect(2 + 2 == 4) }
}""", "Unit Tests"),
    ("""import XCTest
final class LoginTests: XCTestCase {
    func testValidEmail() { XCTAssertTrue(isValid("a@b.com")) }
}""", "Unit Tests"),
    ("""@Test func parsesJSON() async throws {
    let result = try decoder.decode(Model.self, from: data)
    #expect(result.id == 1)
}""", "Unit Tests"),
    ("""final class StoreTests: XCTestCase {
    func testInsert() throws { XCTAssertEqual(store.count, 0) }
}""", "Unit Tests"),

    # Protocol Definition
    ("""protocol Repository {
    associatedtype Item
    func fetch() async throws -> [Item]
    func save(_ item: Item) throws
}""", "Protocol Definition"),
    ("""public protocol LocalAIModel: Sendable {
    func analyze(_ input: String) async throws -> LocalAIResult
}""", "Protocol Definition"),
    ("""protocol Drawable {
    func draw(in rect: CGRect)
    var bounds: CGRect { get }
}""", "Protocol Definition"),

    # Swift Source (generic code that isn't one of the above)
    ("""struct Point {
    var x: Double
    var y: Double
    func distance(to other: Point) -> Double { hypot(x - other.x, y - other.y) }
}""", "Swift Source"),
    ("""enum Direction {
    case north, south, east, west
    var opposite: Direction { self == .north ? .south : .north }
}""", "Swift Source"),
    ("""extension Array where Element: Comparable {
    func secondLargest() -> Element? { sorted().dropLast().last }
}""", "Swift Source"),
    ("""func fibonacci(_ n: Int) -> Int {
    guard n > 1 else { return n }
    return fibonacci(n - 1) + fibonacci(n - 2)
}""", "Swift Source"),
    ("""func gcd(_ a: Int, _ b: Int) -> Int {
    b == 0 ? a : gcd(b, a % b)
}""", "Swift Source"),
    ("""func factorial(_ n: Int) -> Int {
    (1...max(1, n)).reduce(1, *)
}""", "Swift Source"),
    ("""func clamp(_ value: Int, lower: Int, upper: Int) -> Int {
    min(max(value, lower), upper)
}""", "Swift Source"),
    ("""struct Rectangle {
    var width: Double
    var height: Double
    var area: Double { width * height }
}""", "Swift Source"),
    ("""func reversed(_ text: String) -> String {
    String(text.reversed())
}""", "Swift Source"),

    # Notes / Free Text
    ("Remember to refactor the onboarding flow before the next release and ask design for the new icons.",
     "Notes / Free Text"),
    ("The app should support offline mode so users can read articles without a connection.",
     "Notes / Free Text"),
    ("Meeting notes: discuss pricing tiers, finalize the marketing copy, and schedule the beta.",
     "Notes / Free Text"),
    ("This is a great idea but we need to validate it with a few customer interviews first.",
     "Notes / Free Text"),
    ("TODO: write the privacy policy and update the support page with the new contact email.",
     "Notes / Free Text"),
]

texts = [c[0] for c in CORPUS]
labels = [c[1] for c in CORPUS]
X = [counts(t) for t in texts]

pipeline = Pipeline([
    ("vec", DictVectorizer(sparse=False)),
    ("clf", LogisticRegression(max_iter=2000, C=4.0, multi_class="ovr")),
])
pipeline.fit(X, labels)

train_acc = pipeline.score(X, labels)
print(f"Training accuracy: {train_acc:.3f} on {len(texts)} samples, "
      f"{len(pipeline.named_steps['vec'].vocabulary_)} features, "
      f"{len(pipeline.named_steps['clf'].classes_)} classes")

def export():
    """Convert the trained pipeline to Core ML and save the .mlmodel."""
    # Convert to Core ML. Input is the token-count dictionary named "tokens".
    mlmodel = ct.converters.sklearn.convert(
        pipeline,
        input_features="tokens",
        output_feature_names="category",
    )

    spec = mlmodel.get_spec()
    # Friendly metadata + a probability output name we can read from Swift.
    mlmodel.author = "ChiefVenzox"
    mlmodel.short_description = (
        "On-device Swift-source category classifier. Input: {token: count} "
        "dictionary (lowercased [a-z0-9_] tokens). Output: category label + "
        "per-class probabilities."
    )
    mlmodel.input_description["tokens"] = "Bag-of-words token counts from the input text."

    OUT = "SwiftCodeClassifier.mlmodel"
    mlmodel.save(OUT)
    print("Saved", OUT)

    # Report the I/O the Xcode-generated interface will expose.
    print("\n=== Model I/O ===")
    for f in spec.description.input:
        print("input :", f.name, "->", f.type.WhichOneof("Type"))
    for f in spec.description.output:
        print("output:", f.name, "->", f.type.WhichOneof("Type"))
    print("predicted feature name:", spec.description.predictedFeatureName)
    print("predicted prob name   :", spec.description.predictedProbabilitiesName)
    print("classes:", sorted(pipeline.named_steps['clf'].classes_.tolist()))


if __name__ == "__main__":
    export()
