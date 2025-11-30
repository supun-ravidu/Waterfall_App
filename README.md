# 🌊 Waterfall Ticket App

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)

> A sleek, powerful ticket management system built with Flutter and Firebase, designed to streamline ticket sales, user management, and operational oversight for events, services, or businesses.

![App Preview](https://via.placeholder.com/800x400/4A90E2/FFFFFF?text=Waterfall+Ticket+App+Preview)  
*Experience seamless ticket management with our intuitive Flutter app.*

## ✨ Features

### 🎫 Core Functionality
- **Ticket Sales & Management**: Sell tickets with QR code generation for easy validation
- **User Authentication**: Secure login system with role-based access (Admin, Staff, Customer Support)
- **Real-time Database**: Powered by Firebase Firestore for instant data synchronization
- **QR Code Integration**: Generate and scan QR codes for ticket verification

### 👥 User Management
- **Admin Dashboard**: Comprehensive control panel for system administration
- **Staff Creation & Management**: Add and manage staff users with performance tracking
- **Customer Support**: Dedicated interface for handling customer inquiries and purchases
- **Role-Based Access**: Different permissions for admins, staff, and support teams

### 📊 Analytics & Reporting
- **Sales Reports**: Detailed sales analytics with charts and export capabilities
- **Staff Performance**: Monitor and analyze staff productivity metrics
- **System Reports**: Comprehensive system health and usage statistics
- **Audit Logs**: Complete activity tracking for security and compliance

### ⚙️ System Configuration
- **Ticket Settings**: Customize ticket types, pricing, and availability
- **System Configuration**: Fine-tune app settings and parameters
- **Customer Purchases**: View and manage all purchase history

### 🔧 Advanced Features
- **Excel Export**: Export reports and data to Excel files
- **File Sharing**: Share tickets and reports via SMS or other platforms
- **Charts & Visualizations**: Beautiful charts using FL Chart library
- **Cross-Platform**: Runs on Android, iOS, Web, and Desktop

## 🚀 Quick Start

### Prerequisites
- Flutter SDK (^3.9.2)
- Dart SDK (^3.9.2)
- Firebase project with Firestore and Authentication enabled

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/waterfall-ticket-app.git
   cd waterfall-ticket-app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Create a Firebase project at [Firebase Console](https://console.firebase.google.com/)
   - Enable Firestore and Authentication
   - Download `google-services.json` for Android and place it in `android/app/`
   - Configure iOS if needed

4. **Run the app**
   ```bash
   flutter run
   ```

### Firebase Setup Details

1. **Authentication**: Enable Email/Password sign-in
2. **Firestore Rules**: Configure security rules for your data
3. **Storage**: (Optional) For storing ticket images or attachments

## 📱 Screenshots

| Login Screen | Admin Dashboard | Ticket Sales |
|--------------|-----------------|--------------|
| ![Login](https://via.placeholder.com/200x300/4A90E2/FFFFFF?text=Login) | ![Dashboard](https://via.placeholder.com/200x300/4A90E2/FFFFFF?text=Dashboard) | ![Sales](https://via.placeholder.com/200x300/4A90E2/FFFFFF?text=Sales) |

*More screenshots coming soon!*

## 🏗️ Architecture

```
lib/
├── models/          # Data models (User, Ticket, Purchase, etc.)
├── screens/         # UI screens and pages
├── services/        # Business logic and API calls
├── firebase_options.dart  # Firebase configuration
└── main.dart        # App entry point
```

### Key Technologies
- **Frontend**: Flutter with Material Design 3
- **Backend**: Firebase (Firestore, Auth)
- **State Management**: Provider pattern
- **Charts**: FL Chart library
- **QR Codes**: qr_flutter package
- **File Handling**: path_provider, share_plus, excel

## 📖 Usage

### For Administrators
1. Log in with admin credentials
2. Access the admin dashboard to manage users, settings, and view reports
3. Configure ticket types and system parameters
4. Monitor staff performance and system health

### For Staff
1. Log in with staff credentials
2. Sell tickets and generate QR codes
3. View assigned tasks and performance metrics

### For Customer Support
1. Access customer purchase history
2. Handle inquiries and support requests
3. View and manage ticket validations

## 🤝 Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines
- Follow Flutter best practices
- Write clear, documented code
- Add tests for new features
- Update documentation as needed

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Firebase for robust backend services
- Font Awesome for beautiful icons
- All contributors and supporters

## 📞 Support

If you have any questions or need help:
- Open an issue on GitHub
- Check the [documentation](https://docs.flutter.dev/) for Flutter-related questions
- Contact the maintainers

---

**Made with ❤️ using Flutter and Firebase**

*Transforming ticket management, one waterfall at a time.* 🌊
