##  Release and snapshot archives contain exactly the files in MANIFEST.
include Makefile.global

TARDIR = inn-$(VERSION)$(RELEASENUMBER)
TARFILE = $(TARDIR).tar
SNAPDIR = inn-$(SNAPSHOT)-$(SNAPDATE)
release: archive_name = $(TARDIR)
release: archive_file = $(TARFILE).gz
release: version_extra = $(if $(RELEASENUMBER),$(RELEASENUMBER) version)
release: release_readme = $(if $(RELEASENUMBER),README.$(RELEASEEXTENSION))
snapshot: archive_name = $(SNAPDIR)
snapshot: archive_file = $(SNAPDIR).tar.gz
snapshot: version_extra = $(SNAPDATE) snapshot
snapshot: release_readme = README.snapshot
release snapshot:
	@set -e; stage=$$(mktemp -d ./inn-dist.XXXXXXXX); \
	trap 'rm -rf "$$stage"' 0; \
	tree="$$stage/$(archive_name)"; mkdir "$$tree"; \
	sed '1,2d' "$(srcdir)/MANIFEST" > "$$stage/files"; \
	while read -r file description; do \
	    case "$$description" in \
	        *'(Directory)') mkdir -p "$$tree/$$file";; \
	        *) input=$$file; test -f "$$input" || input="$(srcdir)/$$file"; \
	           cp -p "$$input" "$$tree/$$file";; \
	    esac; \
	done < "$$stage/files"; \
	if test -n "$(release_readme)"; then \
	    input="$(release_readme)"; test -f "$$input" || input="$(srcdir)/$$input"; \
	    cp "$$input" "$$tree/"; \
	fi; \
	sed 's/= prerelease/= $(version_extra)/' "$(srcdir)/Makefile.global.in" \
	    > "$$tree/Makefile.global.in"; \
	stamp=$$(date +%Y%m%d%H%M.%S); \
	find "$$tree" -type f -exec touch -t "$$stamp" {} +; \
	(cd "$$stage" && tar cf package.tar "$(archive_name)"); \
	$(GZIP) -9 "$$stage/package.tar"; \
	mv "$$stage/package.tar.gz" "$(archive_file)"

check-manifest:
	$(SED) -e 1,2d -e 's/ .*//' "$(srcdir)/MANIFEST" > LIST.manifest
	$(PERL) "$(srcdir)/support/mkmanifest" "$(srcdir)" "$(CURDIR)" > LIST.real
	diff -u LIST.manifest LIST.real
