🚀 GAPiManager

Installation

Swift Package manager

url: ("https://github.com/thiru-12138/GAPiManager.git", from: "1.0.0")

Run in simulator please enable the below code in WindowGroup

    .onAppear(perform: {
        GAPiManager.shared.isJBSecurityEnabled = false
    })
