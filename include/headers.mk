##  Generate the public headers for both build systems.

$(header_builddir)/inn/portable-getaddrinfo.h: $(header_srcdir)/portable/getaddrinfo.h
	$(SED) 's/"portable\//"inn\/portable-/g' $(header_srcdir)/portable/getaddrinfo.h \
	  | $(SED) -e 's/HAVE_GETADDRINFO/INN_HAVE_GETADDRINFO/g' \
	           -e 's/config\.h/inn\/system.h/g' \
	           -e 's/portable\/socket\.h/inn\/portable-socket.h/g' \
	  > $@

$(header_builddir)/inn/portable-getnameinfo.h: $(header_srcdir)/portable/getnameinfo.h
	$(SED) 's/"portable\//"inn\/portable-/g' $(header_srcdir)/portable/getnameinfo.h \
	  | $(SED) -e 's/HAVE_GETNAMEINFO/INN_HAVE_GETNAMEINFO/g' \
	           -e 's/config\.h/inn\/system.h/g' \
	           -e 's/portable\/socket\.h/inn\/portable-socket.h/g' \
	  > $@

$(header_builddir)/inn/portable-macros.h: $(header_srcdir)/portable/macros.h
	$(SED) 's/"portable\//"inn\/portable-/g' $(header_srcdir)/portable/macros.h \
	  > $@

$(header_builddir)/inn/portable-socket.h: $(header_srcdir)/portable/socket.h
	$(SED) 's/"portable\//"inn\/portable-/g' $(header_srcdir)/portable/socket.h \
	  | $(SED) -e 's/HAVE_BROKEN_IN6_ARE_ADDR_EQUAL/INN_HAVE_BROKEN_IN6_ARE_ADDR_EQUAL/g' \
	           -e 's/HAVE_GETADDRINFO_ADDRCONFIG/INN_HAVE_GETADDRINFO_ADDRCONFIG/g' \
	           -e 's/HAVE_LONG_LONG_INT/INN_HAVE_LONG_LONG_INT/g' \
	           -e 's/HAVE_SOCKLEN_T/INN_HAVE_SOCKLEN_T/g' \
	           -e 's/HAVE_STRUCT_SOCKADDR_SA_LEN/INN_HAVE_STRUCT_SOCKADDR_SA_LEN/g' \
	           -e 's/HAVE_STRUCT_SOCKADDR_STORAGE/INN_HAVE_STRUCT_SOCKADDR_STORAGE/g' \
	           -e 's/HAVE_DECL_INET_ATON/INN_HAVE_DECL_INET_ATON/g' \
	           -e 's/HAVE_DECL_INET_NTOA/INN_HAVE_DECL_INET_NTOA/g' \
	           -e 's/HAVE_INET_ATON/INN_HAVE_INET_ATON/g' \
	           -e 's/HAVE_INET_NTOA/INN_HAVE_INET_NTOA/g' \
	           -e 's/HAVE_INET_NTOP/INN_HAVE_INET_NTOP/g' \
	           -e 's/config\.h/inn\/system.h/g' \
	  > $@

$(header_builddir)/inn/portable-stdbool.h: $(header_srcdir)/portable/stdbool.h
	$(SED) 's/"portable\//"inn\/portable-/g' $(header_srcdir)/portable/stdbool.h \
	  | $(SED) -e 's/HAVE__BOOL/INN_HAVE__BOOL/g' \
	           -e 's/HAVE_STDBOOL_H/INN_HAVE_STDBOOL_H/g' \
	           -e 's/config\.h/inn\/system.h/g' \
	  > $@

$(header_builddir)/inn/system.h: $(header_builddir)/config.h $(header_support)/mksystem
	$(SHELL) $(header_support)/mksystem $(AWK) $(header_builddir)/config.h > $@

$(header_builddir)/inn/version.h: $(header_support)/mkversion $(header_builddir)/../Makefile.global
	(cd $(header_support) && $(SHELL) ./mkversion '$(VERSION)' '$(VERSION_EXTRA)') > $@
