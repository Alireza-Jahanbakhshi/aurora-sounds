#include "utils.h"

#include <flutter_windows.h>
#include <io.h>
#include <stdio.h>
#include <windows.h>

#include <iostream>

void CreateAndAttachConsole() {
  if (::AllocConsole()) {
    FILE *unused;
    if (freopen_s(&unused, "CONOUT$", "w", stdout)) {
      _dup2(_fileno(stdout), 1);
    }
    if (freopen_s(&unused, "CONOUT$", "w", stderr)) {
      _dup2(_fileno(stdout), 2);
    }
    std::ios::sync_with_stdio();
    FlutterDesktopResyncOutputStreams();
  }
}

std::vector<std::string> GetCommandLineArguments() {
  // Convert the UTF-16 command line arguments to UTF-8 for the Engine to use.
  int argc;
  wchar_t** argv = ::CommandLineToArgvW(::GetCommandLineW(), &argc);
  if (argv == nullptr) {
    return std::vector<std::string>();
  }

  std::vector<std::string> command_line_arguments;

  // Skip the first argument as it's the binary name.
  for (int i = 1; i < argc; i++) {
    command_line_arguments.push_back(Utf8FromUtf16(argv[i]));
  }

  ::LocalFree(argv);

  return command_line_arguments;
}

namespace {

constexpr wchar_t kInstanceMutexName[] =
    L"Local\\AuroraSoundsSingleInstance";
constexpr wchar_t kAuroraWindowClass[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr wchar_t kAuroraWindowTitle[] = L"Aurora Sounds";
constexpr ULONG_PTR kLaunchCopyDataId = 0x41555241;

}  // namespace

bool ForwardToRunningInstance(const std::vector<std::string>& arguments) {
  // Keep the first instance's mutex alive for the lifetime of the process.
  static HANDLE instance_mutex = nullptr;
  if (instance_mutex == nullptr) {
    instance_mutex = ::CreateMutexW(nullptr, FALSE, kInstanceMutexName);
    if (instance_mutex == nullptr ||
        ::GetLastError() != ERROR_ALREADY_EXISTS) {
      return false;
    }
  }

  HWND existing = nullptr;
  for (int attempt = 0; attempt < 100 && existing == nullptr; ++attempt) {
    existing = ::FindWindowW(kAuroraWindowClass, kAuroraWindowTitle);
    if (existing == nullptr) {
      ::Sleep(50);
    }
  }
  if (existing == nullptr) {
    return true;
  }

  std::string payload;
  for (size_t i = 0; i < arguments.size(); ++i) {
    if (i > 0) {
      payload.push_back('\n');
    }
    payload += arguments[i];
  }

  COPYDATASTRUCT data = {};
  data.dwData = kLaunchCopyDataId;
  data.cbData = static_cast<DWORD>(payload.size());
  data.lpData = payload.empty() ? nullptr : &payload[0];

  DWORD_PTR send_result = 0;
  LRESULT delivered = ::SendMessageTimeoutW(
      existing, WM_COPYDATA, 0, reinterpret_cast<LPARAM>(&data),
      SMTO_ABORTIFHUNG, 5000, &send_result);
  if (delivered == 0) {
    return false;
  }

  if (::IsIconic(existing)) {
    ::ShowWindow(existing, SW_RESTORE);
  } else {
    ::ShowWindow(existing, SW_SHOW);
  }
  ::SetForegroundWindow(existing);
  return true;
}

std::string Utf8FromUtf16(const wchar_t* utf16_string) {
  if (utf16_string == nullptr) {
    return std::string();
  }
  // First, find the length of the string with a safe upper bound (CWE-126).
  // UNICODE_STRING_MAX_CHARS (32767) is the maximum length of a UNICODE_STRING.
  int input_length = static_cast<int>(wcsnlen(utf16_string, UNICODE_STRING_MAX_CHARS));
  // Now use that bounded length to determine the required buffer size.
  // When an explicit length is passed, WideCharToMultiByte does not include
  // the null terminator in its returned size.
  int target_length = ::WideCharToMultiByte(
      CP_UTF8, WC_ERR_INVALID_CHARS, utf16_string,
      input_length, nullptr, 0, nullptr, nullptr);
  std::string utf8_string;
  if (target_length == 0 || static_cast<size_t>(target_length) > utf8_string.max_size()) {
    return utf8_string;
  }
  utf8_string.resize(target_length);
  int converted_length = ::WideCharToMultiByte(
      CP_UTF8, WC_ERR_INVALID_CHARS, utf16_string,
      input_length, utf8_string.data(), target_length, nullptr, nullptr);
  if (converted_length == 0) {
    return std::string();
  }
  return utf8_string;
}
