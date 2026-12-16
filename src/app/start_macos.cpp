// How a program of this repository starts on a Mac (this fork's file): once more, with the random offset of its code
// turned off.
//
// A saved game is the game's block of memory as it stood, pointers into the program's code among them, and the file
// holds the address of one function of the program, which the program that reads it has to have as well
// (core/sim_heap.cpp, Mine). On Windows a program stands at its linked addresses every time it starts. On a Mac it
// does not: the executable is loaded at a random offset at each start, and on Apple Silicon no other kind links. So
// a game saved on a Mac was refused by the same program that had saved it (2026-12-16: "it was saved by another build
// of the program"). The offset is switched off only where a process is started: a process that finds itself shifted
// starts this program again without the shift, waits for that one, and ends with its status. The first has made
// nothing yet (no log, no thread), so the second is the run.
#if defined(__APPLE__)
#include <mach-o/loader.h>
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

#include <cerrno>
#include <csignal>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <filesystem>

#include "core/hostfs.h"

extern "C" {
extern char** environ;
extern const struct mach_header_64 _mh_execute_header;  // (the linker's, at the head of this executable)
}

namespace {

pid_t g_child = 0;
void Pass(int sig) {
  if (g_child > 0) kill(g_child, sig);
}

// The executable's linked address: that of its __TEXT segment, as the linker wrote it into the file.
uintptr_t LinkedAddress() {
  const auto* head = &_mh_execute_header;
  const auto* cmd = reinterpret_cast<const unsigned char*>(head) + sizeof(struct mach_header_64);
  for (uint32_t i = 0; i < head->ncmds; ++i) {
    const auto* segment = reinterpret_cast<const struct segment_command_64*>(cmd);
    if (segment->cmd == LC_SEGMENT_64 && std::strncmp(segment->segname, "__TEXT", 7) == 0)
      return static_cast<uintptr_t>(segment->vmaddr);
    cmd += segment->cmdsize;
  }
  return 0;
}

}  // namespace

// True where this process's code stands at its linked addresses (the executable's slide is 0), or where it could not
// be started again: the caller goes on. False where another process is the run now: `status` is how that one ended.
bool moho_macos_stands_at_linked_addresses(char** argv, int* status) {
  if (reinterpret_cast<uintptr_t>(&_mh_execute_header) == LinkedAddress()) return true;
  const std::filesystem::path exe = moho::hostfs::ProgramFile();
  posix_spawnattr_t attr;
  posix_spawnattr_init(&attr);
  // (the system's own flag for it, which its public header does not name; a debugger's start uses it too)
  int why = posix_spawnattr_setflags(&attr, 0x0100);
  if (why == 0) why = posix_spawn(&g_child, exe.c_str(), nullptr, &attr, argv, environ);
  posix_spawnattr_destroy(&attr);
  if (why != 0) {  // going on as it stands: nothing is lost but the reading of saved games
    std::fprintf(stderr, "moho64: started at a random address, and could not be started again at its linked ones (%s):"
                          " a saved game will not be read\n", std::strerror(why));
    return true;
  }
  std::signal(SIGINT, Pass);
  std::signal(SIGTERM, Pass);
  std::signal(SIGHUP, Pass);
  std::signal(SIGQUIT, Pass);
  int how = 0;
  while (waitpid(g_child, &how, 0) < 0 && errno == EINTR) {
  }
  if (WIFEXITED(how)) *status = WEXITSTATUS(how);
  else if (WIFSIGNALED(how)) *status = 128 + WTERMSIG(how);
  return false;
}
#endif
