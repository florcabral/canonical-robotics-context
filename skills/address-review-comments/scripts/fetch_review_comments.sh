#!/usr/bin/env bash
# Print the open review feedback on a pull request as one JSON document.
#
# Usage: fetch_review_comments.sh [<number> | <url> | <branch>]
#
# With no argument, uses the pull request of the current branch.
# Requires the GitHub CLI (gh), authenticated for the repository.
#
# Output fields:
#   threads      unresolved inline review threads, with every comment in each
#   reviews      review summaries that have a body
#   discussion   comments on the pull request conversation
#   resolved_threads_skipped   number of resolved threads left out
#   truncated    true if a list had more than 100 entries and was cut

set -eu

if ! command -v gh >/dev/null 2>&1; then
  echo "error: the GitHub CLI (gh) is not installed" >&2
  exit 1
fi

if [ "$#" -gt 0 ]; then
  url=$(gh pr view "$1" --json url --jq .url)
else
  url=$(gh pr view --json url --jq .url)
fi

case "$url" in
  https://*/*/*/pull/*) ;;
  *)
    echo "error: could not resolve a pull request URL (got: $url)" >&2
    exit 1
    ;;
esac

host=$(echo "$url" | sed -E 's#^https://([^/]+)/.*#\1#')
owner=$(echo "$url" | sed -E 's#^https://[^/]+/([^/]+)/.*#\1#')
repo=$(echo "$url" | sed -E 's#^https://[^/]+/[^/]+/([^/]+)/.*#\1#')
number=$(echo "$url" | sed -E 's#.*/pull/([0-9]+).*#\1#')

gh api graphql --hostname "$host" \
  -F owner="$owner" -F repo="$repo" -F number="$number" \
  -f query='
query($owner: String!, $repo: String!, $number: Int!) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      url
      title
      author { login }
      reviewThreads(first: 100) {
        pageInfo { hasNextPage }
        nodes {
          isResolved
          isOutdated
          path
          line
          originalLine
          comments(first: 50) {
            pageInfo { hasNextPage }
            nodes { author { login } url body }
          }
        }
      }
      reviews(first: 100) {
        pageInfo { hasNextPage }
        nodes { author { login } state url body }
      }
      comments(first: 100) {
        pageInfo { hasNextPage }
        nodes { author { login } url body }
      }
    }
  }
}' \
  --jq '
.data.repository.pullRequest as $pr
| {
    url: $pr.url,
    title: $pr.title,
    author: ($pr.author.login // "ghost"),
    resolved_threads_skipped: ([$pr.reviewThreads.nodes[] | select(.isResolved)] | length),
    truncated: (
      $pr.reviewThreads.pageInfo.hasNextPage
      or $pr.reviews.pageInfo.hasNextPage
      or $pr.comments.pageInfo.hasNextPage
      or ([$pr.reviewThreads.nodes[] | .comments.pageInfo.hasNextPage] | any)
    ),
    threads: [
      $pr.reviewThreads.nodes[]
      | select(.isResolved | not)
      | {
          path: .path,
          line: (.line // .originalLine),
          outdated: .isOutdated,
          comments: [.comments.nodes[] | {author: (.author.login // "ghost"), url: .url, body: .body}]
        }
    ],
    reviews: [
      $pr.reviews.nodes[]
      | select(.body != "")
      | {author: (.author.login // "ghost"), state: .state, url: .url, body: .body}
    ],
    discussion: [
      $pr.comments.nodes[]
      | {author: (.author.login // "ghost"), url: .url, body: .body}
    ]
  }'
