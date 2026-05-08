import SwiftUI

struct VisionAlbumView: View {
    @AppStorage("visionImagePaths") private var visionImagePathsData: Data = Data()
    @Environment(\.dismiss) private var dismiss
    
    @State private var imagePaths: [String] = []
    
    let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                if imagePaths.isEmpty {
                    VStack {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("업로드된 사진이 없습니다")
                            .foregroundColor(.gray)
                            .padding()
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 2) {
                            ForEach(imagePaths, id: \.self) { filename in
                                if let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(filename),
                                   let data = try? Data(contentsOf: url),
                                   let uiImage = UIImage(data: data) {
                                    
                                    ZStack(alignment: .topTrailing) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(minWidth: 0, maxWidth: .infinity)
                                            .aspectRatio(1, contentMode: .fill)
                                            .clipped()
                                            .contentShape(Rectangle()) // 터치 영역 확보
                                        
                                        Button(action: {
                                            deleteImage(filename: filename)
                                        }) {
                                            Image(systemName: "trash.circle.fill")
                                                .font(.title2)
                                                .foregroundColor(.red)
                                                .background(Circle().fill(Color.white))
                                        }
                                        .padding(8)
                                    }
                                    .cornerRadius(8)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("비전 보드 앨범")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.white)
                    }
                }
            }
            .navigationBarBackButtonHidden(true)
            .onAppear {
                loadPaths()
            }
        }
    }
    
    private func loadPaths() {
        if let decoded = try? JSONDecoder().decode([String].self, from: visionImagePathsData) {
            imagePaths = decoded
        }
    }
    
    private func deleteImage(filename: String) {
        if let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(filename) {
            try? FileManager.default.removeItem(at: url)
        }
        
        imagePaths.removeAll { $0 == filename }
        if let encoded = try? JSONEncoder().encode(imagePaths) {
            visionImagePathsData = encoded
        }
    }
}
