##  Nonrecursive build of the storage manager and its libraries.

include Makefile.libs
include storage/methods.am
include history/methods.am

AM_CPPFLAGS = -I$(builddir)/include -I$(srcdir)/include \
    -I$(builddir)/storage -I$(srcdir)/storage -I$(builddir)/history \
    -I$(srcdir)/history -I$(builddir)/storage/ovsqlite \
    -I$(builddir)/history/hissqlite -I$(srcdir)/tests \
    $(SQLITE3_CPPFLAGS) $(BDB_CPPFLAGS) $(ZLIB_CPPFLAGS)
# INN's hand-written makefiles set $(top) for their libtool commands.
LIBTOOL = $(SHELL) $(top_builddir)/libtool

# Both SQLite and Berkeley DB storage may use compression.
storage_ldflags = $(BDB_LDFLAGS) $(SQLITE3_LDFLAGS) $(ZLIB_LDFLAGS)
storage_libs = $(BDB_LIBS) $(SQLITE3_LIBS) $(ZLIB_LIBS)

# Keep libtool's normal shared/static behavior in a build without installation.
noinst_LTLIBRARIES = lib/libinn.la storage/libinnstorage.la history/libinnhist.la
lib_libinn_la_LDFLAGS = -rpath $(libdir) -version-info $(libinn_version) \
    $(SQLITE3_LDFLAGS) $(ZLIB_LDFLAGS)
lib_libinn_la_LIBADD = $(LTLIBOBJS) $(SQLITE3_LIBS) $(ZLIB_LIBS)
lib_libinn_la_SOURCES = $(libinn_sources)

storage_libinnstorage_la_SOURCES = storage/expire.c storage/interface.c \
    storage/methods.c storage/ov.c storage/overdata.c storage/overview.c \
    storage/ovmethods.c storage/tombstone.c $(storage_method_sources)
storage_libinnstorage_la_LDFLAGS = -rpath $(libdir) -version-info $(libinnstorage_version) \
    $(storage_ldflags)
storage_libinnstorage_la_LIBADD = lib/libinn.la $(storage_libs)

history_libinnhist_la_SOURCES = history/his.c history/hismethods.c \
    $(history_method_sources)
history_libinnhist_la_LDFLAGS = -rpath $(libdir) -version-info $(libinnhist_version) \
    $(storage_ldflags)
history_libinnhist_la_LIBADD = storage/libinnstorage.la lib/libinn.la $(storage_libs)

# The storage and history APIs refer to one another when linked statically.
inn_libraries = storage/libinnstorage.la history/libinnhist.la \
    storage/libinnstorage.la lib/libinn.la $(storage_libs)
noinst_PROGRAMS = frontends/sm
frontends_sm_LDFLAGS = $(storage_ldflags)
frontends_sm_LIBTOOLFLAGS = --preserve-dup-deps
frontends_sm_SOURCES = frontends/sm.c
frontends_sm_LDADD = $(inn_libraries)

check_PROGRAMS = tests/runtests tests/lib/bloom-hiswalk.t tests/lib/hissqlite.t
tests_runtests_SOURCES = tests/runtests.c
tests_lib_bloom_hiswalk_t_LDFLAGS = $(storage_ldflags)
tests_lib_bloom_hiswalk_t_LIBTOOLFLAGS = --preserve-dup-deps
tests_lib_bloom_hiswalk_t_SOURCES = tests/lib/bloom-hiswalk-t.c tests/tap/basic.c
tests_lib_bloom_hiswalk_t_LDADD = $(inn_libraries)
tests_lib_hissqlite_t_LDFLAGS = $(storage_ldflags)
tests_lib_hissqlite_t_LIBTOOLFLAGS = --preserve-dup-deps
tests_lib_hissqlite_t_SOURCES = tests/lib/hissqlite-t.c tests/tap/basic.c
tests_lib_hissqlite_t_LDADD = $(inn_libraries)

check-local: $(check_PROGRAMS)
	cd tests && ./runtests -s "$(abs_srcdir)/tests" -b "$(abs_builddir)/tests" \
	    lib/bloom-hiswalk lib/hissqlite

header_builddir = include
header_srcdir = $(srcdir)/include
header_support = $(srcdir)/support
VERSION_EXTRA = $(shell $(SED) -n 's/^VERSION_EXTRA[[:space:]]*=[[:space:]]*//p' Makefile.global)
include include/headers.mk

public_headers = include/inn/portable-getaddrinfo.h include/inn/portable-getnameinfo.h \
    include/inn/portable-macros.h include/inn/portable-socket.h \
    include/inn/portable-stdbool.h include/inn/system.h include/inn/version.h
storage_tables = storage/methods.c storage/methods.h storage/ovmethods.c storage/ovmethods.h
history_tables = history/hismethods.c history/hismethods.h
sql_inputs = storage/ovsqlite/sql-read.sql history/hissqlite/hissqlite-init.sql \
    history/hissqlite/hissqlite-main.sql history/hissqlite/hissqlite-read.sql
BUILT_SOURCES = $(public_headers) $(storage_tables) $(history_tables) \
    $(sql_inputs:.sql=.c) $(sql_inputs:.sql=.h)
CLEANFILES = $(BUILT_SOURCES) storage/Make.methods history/Make.methods

# Automake includes these fragments when generating Makefile.in.
storage_descriptors = $(wildcard $(srcdir)/storage/*/*method.config)
history_descriptors = $(wildcard $(srcdir)/history/*/hismethod.config)
$(srcdir)/storage/methods.am: $(storage_descriptors)
$(srcdir)/history/methods.am: $(history_descriptors)
method_lists = $(srcdir)/storage/methods.am $(srcdir)/history/methods.am
$(method_lists): %/methods.am: %/buildconfig.in
	cd "$(@D)" && $(PERL) buildconfig.in --automake >methods.am.$$$$ \
	    && mv methods.am.$$$$ methods.am

# A parallel build runs each generator once for all of its outputs.
$(storage_tables) &: $(srcdir)/storage/buildconfig.in $(srcdir)/storage/methods.am
	$(MKDIR_P) storage
	cd $(srcdir)/storage && $(PERL) buildconfig.in "$(abs_builddir)/storage"

$(history_tables) &: $(srcdir)/history/buildconfig.in $(srcdir)/history/methods.am
	$(MKDIR_P) history
	cd $(srcdir)/history && $(PERL) buildconfig.in "$(abs_builddir)/history"

%.c %.h: %.sql $(srcdir)/lib/sqlite-helper-gen.in
	$(MKDIR_P) $(dir $*)
	$(PERL) $(srcdir)/lib/sqlite-helper-gen.in --output-dir "$(dir $*)" "$<"

# Named targets must also work before the compiler has written depfiles.
$(lib_libinn_la_OBJECTS) $(LTLIBOBJS) $(storage_libinnstorage_la_OBJECTS) \
$(history_libinnhist_la_OBJECTS) $(frontends_sm_OBJECTS) \
$(tests_lib_bloom_hiswalk_t_OBJECTS) $(tests_lib_hissqlite_t_OBJECTS): | $(public_headers)
$(storage_libinnstorage_la_OBJECTS): | $(storage_tables)
$(history_libinnhist_la_OBJECTS): | $(history_tables)
storage/ovsqlite/ovsqlite.lo: storage/ovsqlite/sql-read.h
history/hissqlite/hissqlite.lo: history/hissqlite/hissqlite-init.h \
    history/hissqlite/hissqlite-main.h history/hissqlite/hissqlite-read.h
