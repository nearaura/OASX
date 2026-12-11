#pragma once

// Stand-in for the ATL header `atlstr.h`.
//
// `flutter_secure_storage_windows` 4.x compiles C++ that includes <atlstr.h> and uses
// the CA2W / CW2A conversion macros (members `m_psz`, implicit conversion to
// LPCWSTR / LPCSTR). Without the Visual Studio "C++ ATL" component that include
// fails to compile, although nothing else from ATL is used. This header only
// implements the semantics the plugin relies on.
//
// `app/windows/CMakeLists.txt` adds this directory to the plugin target only when
// the system cannot find a real atlstr.h, so machines with ATL keep using the
// original header. Delete this file once upstream drops the ATL dependency.
//
// Kept ASCII-only on purpose: MSVC reads sources as the ANSI code page here, and a
// non-ASCII comment whose trailing byte is '\' would swallow the next line.

#include <windows.h>

#include <string>

/// Narrow to wide, same meaning as ATL `CA2W` (default CP_ACP).
class CAtlA2WShim {
 public:
  explicit CAtlA2WShim(LPCSTR source, UINT codePage = CP_ACP) {
    if (source == nullptr || *source == '\0') {
      m_psz = const_cast<LPWSTR>(L"");
      return;
    }
    const int length = MultiByteToWideChar(codePage, 0, source, -1, nullptr, 0);
    if (length <= 0) {
      m_psz = const_cast<LPWSTR>(L"");
      return;
    }
    wide_.resize(static_cast<size_t>(length));
    MultiByteToWideChar(codePage, 0, source, -1, &wide_[0], length);
    m_psz = const_cast<LPWSTR>(wide_.c_str());
  }

  operator LPCWSTR() const { return m_psz; }

  LPWSTR m_psz = nullptr;

 private:
  std::wstring wide_;
};

/// Wide to narrow, same meaning as ATL `CW2A` (default CP_ACP).
class CAtlW2AShim {
 public:
  explicit CAtlW2AShim(LPCWSTR source, UINT codePage = CP_ACP) {
    if (source == nullptr || *source == L'\0') {
      m_psz = const_cast<LPSTR>("");
      return;
    }
    const int length = WideCharToMultiByte(
        codePage, 0, source, -1, nullptr, 0, nullptr, nullptr);
    if (length <= 0) {
      m_psz = const_cast<LPSTR>("");
      return;
    }
    narrow_.resize(static_cast<size_t>(length));
    WideCharToMultiByte(
        codePage, 0, source, -1, &narrow_[0], length, nullptr, nullptr);
    m_psz = const_cast<LPSTR>(narrow_.c_str());
  }

  operator LPCSTR() const { return m_psz; }

  LPSTR m_psz = nullptr;

 private:
  std::string narrow_;
};

#define CA2W CAtlA2WShim
#define CW2A CAtlW2AShim