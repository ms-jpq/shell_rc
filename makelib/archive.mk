.PHONY: s3 push pull

push pull s3:
	./libexec/s3.sh '$@'
