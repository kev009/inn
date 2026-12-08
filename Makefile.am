##  All paths are relative to the top-level build or source directory.
##  Keep COPT as an alternative spelling for compiler flags on the command line.
COPT = @CFLAGS@
CFLAGS = $(COPT)
WARNINGS = $(CC_WARNINGS)
sql_inputs =


include Makefile.libs
include storage/methods.am
include history/methods.am

AM_CPPFLAGS = -I$(builddir)/include -I$(srcdir)/include \
    -I$(builddir)/storage -I$(srcdir)/storage -I$(builddir)/history \
    -I$(srcdir)/history -I$(srcdir)/tests \
    $(SQLITE3_CPPFLAGS) $(BDB_CPPFLAGS) $(ZLIB_CPPFLAGS)

# Both SQLite and Berkeley DB storage may use compression.
storage_ldflags = $(BDB_LDFLAGS) $(SQLITE3_LDFLAGS) $(ZLIB_LDFLAGS)
storage_libs = $(BDB_LIBS) $(SQLITE3_LIBS) $(ZLIB_LIBS)

# Keep libtool's normal shared/static behavior in a build without installation.
inn_library = lib/libinn.la
storage_library = storage/libinnstorage.la
history_library = history/libinnhist.la
noinst_LTLIBRARIES = $(inn_library) $(storage_library) $(history_library)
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
inn_libraries = $(storage_library) $(history_library) $(storage_library) \
    $(inn_library) $(storage_libs)
AM_LDFLAGS = $(storage_ldflags)

include support/programs.am
include support/daemons.am
noinst_PROGRAMS = $(control_programs) $(authprogs_programs) $(backends_programs) $(expire_programs) \
    $(frontends_programs) $(storage_method_programs) $(history_method_programs) \
    innd/innd innd/tinyleaf nnrpd/nnrpd innfeed/innfeed innfeed/imapfeed
check_PROGRAMS =
EXTRA_PROGRAMS = innfeed/tst $(frontends_optional) $(contrib_programs)

VERSION_EXTRA = $(shell $(SED) -n 's/^VERSION_EXTRA[[:space:]]*=[[:space:]]*//p' Makefile.global)
include include/headers.mk

public_headers = include/inn/portable-getaddrinfo.h include/inn/portable-getnameinfo.h \
    include/inn/portable-macros.h include/inn/portable-socket.h \
    include/inn/portable-stdbool.h include/inn/system.h include/inn/version.h
storage_tables = storage/methods.c storage/methods.h storage/ovmethods.c storage/ovmethods.h
history_tables = history/hismethods.c history/hismethods.h
parser_sources = innfeed/config_l.c innfeed/config_y.c innfeed/config_y.h
distributed_sources = $(storage_tables) $(history_tables) $(parser_sources) \
    $(sql_inputs:.sql=.c) $(sql_inputs:.sql=.h)
BUILT_SOURCES = $(public_headers) $(distributed_sources)
CLEANFILES = $(public_headers) $(public_headers:%=%.tmp) lib/sqlite-helper-gen
MAINTAINERCLEANFILES = $(distributed_sources)
DISTCLEANFILES =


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

lib/sqlite-helper-gen: $(srcdir)/lib/sqlite-helper-gen.in support/fixscript
	$(MKDIR_P) lib
	$(SHELL) support/fixscript -i "$<" "$@"

%.c %.h: %.sql lib/sqlite-helper-gen
	$(MKDIR_P) $(dir $*)
	$(PERL) lib/sqlite-helper-gen --output-dir "$(dir $*)" "$<"

# Named targets need generated headers before there are compiler depfiles.
$(LTLIBOBJS) lib/perl.o lib/canlock.o: | $(public_headers)
$(storage_libinnstorage_la_OBJECTS): | $(storage_tables)
$(history_libinnhist_la_OBJECTS): | $(history_tables)
$(storage_buffindexed_buffindexed_d_OBJECTS): | $(storage_tables)

.PHONY: production bootstrap warnings optional depend profiled
production: $(noinst_PROGRAMS) $(noinst_LTLIBRARIES)
bootstrap: $(distributed_sources)
warnings: override CFLAGS += $(WARNINGS)
warnings: all
optional: $(frontends_optional)

# Dependency tracking is integrated into each compiler invocation.
depend: all

include support/profile.am
include tests/tests.am
include support/workflows.am

# Automake names an object list for each program. Include normal, optional
# and test programs so a direct target also builds its headers from scratch.
program_key = $(subst .,_,$(subst -,_,$(subst /,_,$(1))))
program_objects = $(foreach target,$(noinst_PROGRAMS) $(EXTRA_PROGRAMS) \
    $(check_PROGRAMS),$($(call program_key,$(target))_OBJECTS))
$(program_objects): | $(public_headers)
# Preserve the storage/history archive order when linking static programs.
$(noinst_PROGRAMS) $(EXTRA_PROGRAMS) $(check_PROGRAMS): private AM_LIBTOOLFLAGS = --preserve-dup-deps
library_objects = $(foreach target,$(noinst_LTLIBRARIES) $(check_LIBRARIES) \
    $(EXTRA_LIBRARIES),$($(call program_key,$(target))_OBJECTS))
$(library_objects): | $(public_headers)
storage/ovsqlite/%.o storage/ovsqlite/%.lo: private AM_CPPFLAGS += -I$(builddir)/storage/ovsqlite
history/hissqlite/%.o history/hissqlite/%.lo: private AM_CPPFLAGS += -I$(builddir)/history/hissqlite

include support/compat.am
