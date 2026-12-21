#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {

constexpr ULONG_PTR kLaunchCopyDataId = 0x41555241;

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  launch_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "aurora_sounds/launch",
          &flutter::StandardMethodCodec::GetInstance());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    flutter_ready_ = true;
    this->Show();
    this->FlushPendingLaunchArguments();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  launch_channel_ = nullptr;
  pending_launch_arguments_.clear();
  flutter_ready_ = false;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::FlushPendingLaunchArguments() {
  if (!flutter_ready_ || !launch_channel_ ||
      pending_launch_arguments_.empty()) {
    return;
  }

  flutter::EncodableList arguments;
  for (const auto& argument : pending_launch_arguments_) {
    arguments.push_back(flutter::EncodableValue(argument));
  }
  pending_launch_arguments_.clear();
  launch_channel_->InvokeMethod(
      "openFiles", std::make_unique<flutter::EncodableValue>(arguments));
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_COPYDATA) {
    const auto* data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
    if (data != nullptr && data->dwData == kLaunchCopyDataId) {
      if (data->lpData != nullptr && data->cbData > 0) {
        const char* bytes = static_cast<const char*>(data->lpData);
        size_t start = 0;
        while (start < data->cbData) {
          size_t end = start;
          while (end < data->cbData && bytes[end] != '\n') {
            ++end;
          }
          if (end > start) {
            pending_launch_arguments_.emplace_back(bytes + start, end - start);
          }
          start = end + 1;
        }
      }
      if (flutter_ready_) {
        FlushPendingLaunchArguments();
      }
      if (::IsIconic(hwnd)) {
        ::ShowWindow(hwnd, SW_RESTORE);
      } else {
        ::ShowWindow(hwnd, SW_SHOW);
      }
      ::SetForegroundWindow(hwnd);
      return TRUE;
    }
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
