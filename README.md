# aboodMacApp: A Feature-Rich System Monitoring App for macOS

[![Build Status](https://img.shields.io/badge/build-passing-green)](https://github.com/YOUR_USERNAME/aboodMacApp/actions)
[![License](https://img.shields.io/github/license/YOUR_USERNAME/aboodMacApp)](LICENSE)
[![Language](https://img.shields.io/badge/language-Swift-brightgreen)](https://swift.org)

## Overview

aboodMacApp is a comprehensive system monitoring application for macOS, designed to provide users with an intuitive and customizable interface to monitor various aspects of their system in real-time. It addresses the common need for detailed system information at a glance by offering features such as live activity tracking, notch-based UI animations, and granular settings control. This project aims to enhance user productivity and awareness of their computer's status through an elegant and efficient design.

## Table of Contents
- [Overview](#overview)
- [Why This Project Matters](#why-this-project-matters)
- [Features](#features)
  - [Live Activity Tracking](#live-activity-tracking)
  - [Notch-based UI Animations](#notch-based-ui-animations)
  - [Customizable Settings](#customizable-settings)
  - [System Monitoring](#system-monitoring)
  - [Automated Launch and Updates](#automated-launch-and-updates)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Folder Structure](#folder-structure)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Configuration](#configuration)
- [Running the Project](#running-the-project)
  - [Development Mode](#development-mode)
  - [Production Mode](#production-mode)
- [Usage](#usage)
- [Screenshots](#screenshots)
- [API Documentation](#api-documentation)
- [Testing](#testing)
- [Roadmap / Future Ideas](#roadmap--future-ideas)
- [Contributing](#contributing)
- [License](#license)
- [Author](#author)

## Why This Project Matters

aboodMacApp addresses a significant gap in macOS utility applications by providing users with an all-in-one solution for monitoring and managing system activities. The application is particularly useful for power users, developers, and administrators who require real-time insights into their computer's performance without cluttering the desktop or requiring constant attention to separate tools.

One of the primary problems aboodMacApp solves is the need for a centralized dashboard that can handle multiple tasks simultaneously, such as monitoring battery levels, adjusting system brightness, managing network connections (like VPN and hotspot), and controlling volume settings. This centralized approach enhances user productivity by reducing the time spent switching between different applications to monitor these parameters.

Furthermore, aboodMacApp's notch-based UI animations provide a visually engaging way to convey information about ongoing activities and system states. The application's ability to expand and contract based on hover events or specific activity triggers ensures that users are always informed without being overwhelmed by constant notifications.

## Features

### Live Activity Tracking
aboodMacApp includes a live activity tracking feature that continuously monitors various subsystems such as volume, brightness, focus mode, VPN connectivity, do-not-disturb (DND) status, and hotspot usage. This feature provides real-time updates on these parameters through the `LiveActivityManager` class, which polls macOS subsystems at regular intervals to ensure up-to-date information.

### Notch-based UI Animations
The application utilizes a unique notch design that animates based on user interaction or system events. The `NotchManager` class manages the expansion and contraction of this notch, providing visual feedback for active panels such as now playing, system monitor, quick actions, and live activities. This feature enhances user engagement by offering an interactive way to access and manage system settings.

### Customizable Settings
aboodMacApp offers extensive customization options through a comprehensive settings interface. Users can configure various aspects of the application's behavior, including launch preferences, appearance settings, notch animations, now playing displays, system monitoring configurations, gestures controls, and live activities management. This flexibility allows users to tailor the application to their specific needs.

### System Monitoring
The core functionality of aboodMacApp involves continuous system monitoring through multiple channels such as volume control, brightness adjustment, battery level tracking, focus mode management, and network status updates (VPN, hotspot). The `SystemMonitorManager` class plays a crucial role in collecting and publishing these metrics, enabling users to stay informed about their system's performance at all times.

### Automated Launch and Updates
Users can configure aboodMacApp to launch automatically on startup and manage automatic updates through the application settings. This ensures that the utility is always available when needed and keeps users updated with the latest features and improvements without manual intervention.

## Architecture

aboodMacApp follows a modular architecture designed for flexibility, scalability, and maintainability. The system is composed of several key components:

- **Live Activity Manager**: Manages polling of various macOS subsystems to provide real-time activity updates.
- **Notch Manager**: Handles the expansion and contraction logic for the notch-based UI animations.
- **System Monitor Manager**: Collects and publishes data on system performance metrics such as volume, brightness, battery level, focus mode status, etc.
- **Media Manager**: Manages media playback information including artwork and artist details.
- **App Delegate**: Coordinates startup and shutdown activities, managing resources and ensuring proper initialization of managers and controllers.

Data flows through the application in a hierarchical manner:
1. The `LiveActivityManager` polls subsystems for real-time data.
2. This data is then processed by the `SystemMonitorManager`.
3. Notch animations are triggered based on activity states managed by the `NotchManager`.
4. Settings changes are handled by the `AppState` and propagated through environment objects.

This architecture ensures that each component operates independently while maintaining a cohesive system-wide performance monitoring experience.

## Tech Stack

| Technology | Purpose | Version |
|------------|---------|---------|
| Swift      | Primary language for development         | 5.x     |
| AppKit     | macOS UI framework                      | Latest Stable Release   |
| SwiftUI    | User Interface Development               | Latest Stable Release   |

## Folder Structure

```plaintext
aboodMacApp/
├── ActivityAndDropManagers.swift           # Handles activity and drop zone management logic.
├── AppDelegate.swift                        # Manages application lifecycle events.
├── AppState.swift                           # Manages global app state variables using @AppStorage.
├── CODE_OF_CONDUCT.md                       # Code of conduct for contributors.
├── CONTRIBUTING.md                          # Guidelines for contributing to the project.
├── LICENSE                                  # License information for the project.
├── LiveActivity.swift                       # Enum defining different live activity types.
├── MediaManager.swift                       # Manages media playback details.
├── MediaModel.swift                         # Models data related to media playback.
├── NotchFlowApp.swift                       # Entry point of the application, defines main scene.
├── NotchManager.swift                       # Handles notch expansion and animation logic.
├── NotchState.swift                         # Enum defining different states of the notch UI.
├── NotchView.swift                          # SwiftUI view for the notch-based UI.
├── NotchWindowController.swift              # Manages the window containing the notch interface.
├── project.pbxproj                          # Xcode project file configuration.
├── README.md                                # Detailed documentation about the project.
├── SECURITY.md                              # Security guidelines and best practices.
├── SettingsView.swift                       # Main settings view for user customization.
├── SystemMetrics.swift                      # Collects system metrics like volume, brightness, etc.
├── SystemMonitorAndDropZoneViews.swift      # Manages UI elements related to system monitoring and drop zones.
```

## Prerequisites

To set up aboodMacApp locally, you need the following:

- **Xcode**: The latest stable version of Xcode installed on your macOS machine.
- **Swift Package Manager (SPM)**: Ensure that Swift Package Manager is properly configured.

No additional accounts or API keys are required for basic setup and usage.

## Installation

To install aboodMacApp from a clean environment, follow these steps:

1. Clone the repository:
   ```bash
   git clone https://github.com/YOUR_USERNAME/aboodMacApp.git
   cd aboodMacApp
   ```

2. Open the project in Xcode:
   - Launch Xcode and select "File" > "Open Workspace".
   - Navigate to the `aboodMacApp.xcworkspace` file located within the cloned directory.

3. Ensure your development environment is set up correctly by verifying that you have the latest version of Swift installed on your machine.

4. Build and run the project:
   - Click the play button in Xcode to build and launch the application.
   
## Configuration

The following configuration options are available through the `AppState.swift` file:

- **launchAtLogin**: Toggles whether aboodMacApp should automatically start when you log into your macOS account (default: false).
- **startMinimized**: Determines if aboodMacApp starts minimized in the system tray or as a full window on launch (default: true).
- **autoUpdates**: Enables automatic updates for the application based on available releases (default: true).

These settings can be modified within Xcode by navigating to the `AppState.swift` file and adjusting the values of the corresponding @AppStorage properties.

## Running the Project

### Development Mode
To run aboodMacApp in development mode:

1. Open the project in Xcode.
2. Select a suitable scheme (e.g., `aboodMacApp`) from the drop-down menu at the top left corner of Xcode.
3. Click the play button to build and launch the application.

### Production Mode
For production deployment, follow these steps:

1. Ensure all necessary configurations are set in the `AppState.swift` file.
2. Archive the project by selecting "Product" > "Archive".
3. Distribute the archived package via App Store Connect or another appropriate distribution channel.

## Usage

Here are some real-world usage examples and commands derived from the actual code:

- **Launching aboodMacApp**: Simply click on the app icon in your Applications folder or use Spotlight to search for it.
  
- **Customizing Appearance Settings**:
  ```swift
  let colorScheme = AppState.shared.colorSchemeRaw // "system", "light", or "dark"
  ```

- **Enabling Live Activity Tracking**:
  ```swift
  LiveActivityManager.shared.start()
  ```

## Screenshots

Due to the dynamic nature of aboodMacApp, screenshots are not provided. However, you can easily view and interact with the application by building and running it in Xcode.

## API Documentation

aboodMacApp does not expose any public APIs for external consumption at this time. It is primarily designed as a standalone macOS utility.

## Testing

As of now, there are no specific testing frameworks or test suites configured within aboodMacApp. Future development may include adding unit tests and integration tests to ensure robustness across various scenarios.

## Roadmap / Future Ideas

- **Enhanced Notification System**: Implementing more sophisticated notifications for critical system events.
- **Performance Profiling**: Adding performance profiling tools to monitor resource usage in real-time.
- **Dark Mode Support**: Enhancing the UI experience by providing dark mode support.
- **Third-party Integration**: Allowing users to integrate third-party applications or services via APIs.

## Contributing

Contributions are welcome! Before contributing, please read through our [CONTRIBUTING.md](CONTRIBUTING.md) guidelines. Ensure that you adhere to the code of conduct outlined in [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

To contribute:
1. Fork this repository.
2. Create a new branch for your changes.
3. Commit your changes and push them to your fork.
4. Open a pull request detailing your proposed changes.

## License

aboodMacApp is released under the [MIT License](LICENSE). See the LICENSE file for more details.

## Author

- **[Your Name]** - GitHub: [@YOUR_USERNAME]()

Feel free to reach out if you have any questions or feedback!