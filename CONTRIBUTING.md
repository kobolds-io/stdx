# Contributing

Thank you for contributing to the project! The fact that you're even reading this means that you're awesome!

## Table of Contents

1. [Contributing](#contributing)
   1. [Overview](#overview)
   2. [AI Policy](#ai-policy)
   3. [Development Process](#development-process)
   4. [Merge Requests](#merge-requests)
   5. [Issues](#issues)
   6. [Code of Conduct](#code-of-conduct)
   7. [Coding Style](#coding-style)
   8. [License](#license)

## Overview

There are all kinds of contributors and most of them are valuable. Helping with documentation and examples are great way to start contributing to this project. Adding suggestions for features, reporting bugs or even fixing stuff yourself are always appreciated.

## AI Policy

I am not opposed to AI coding assistants but I am not going to encourage their use in this project at all. If you are just trying to get brownie points for contributing to an open source project then I'd encourage you to spend your tokens somewhere else. Any AI generated content must be explicitly declared by stating what tool and what models are used.

## Development Process

Contributions can be made through merge requests, creating issues or commenting on existing issues. All code changes are reviewed by myself and merged based on the following criteria.

1. they fix something that is broken
1. they add something useful
1. they comply with the style and taste of the project
1. they are in line with the goals of the library

## Merge Requests

I welcome merge requests. If you are planning on doing a larger chunk of work or want to change the API, make sure to file an issue first to get feedback on your idea. **Note** Comments on pull requests are not personal attacks on you.

1. Fork the repo and create your branch from `main`.
2. name your branch relative to what you're contributing. These make it really easy to see what you're trying to do.
   1. features start with `feature/`
   1. bug fixes start with `bugfix/`
   1. devops changes start with `devops/`
   1. documentation changes start with `docs/`
   1. chores changes start with `chore/`
3. If you've added code that should be tested, add tests. This will likely be most code.
4. Ensure the test suite passes and your code lints.
5. add benchmarks if you are addressing performance.
6. Consider squashing your commits (`git rebase -i`).
7. In the merge request, link to an issue or provide more context on the intentions of your contributions.

## Issues

Before you open an issue, please make sure to check out the open issues to see if your topic is already covered.

Open an issue with the following information

1. Description - Describe the issue with all relevant details, screenshots, links and more
2. Requirements - Add a list of requirements that must be met in order to consider this issue closed

## Code of Conduct

Don't be an mean. Just be cool. If you aren't, I'm just gonna ban you.

## Coding Style

- Match the style you see used in the rest of the project. This includes formatting, naming things in code, naming things in documentation.
- use `zig fmt` on your code changes before submitting.
- comments are 120 characters wide

<!-- TODO: link to ben's zig coding style guide -->

## License

By contributing to `stdx`, you agree that your contributions will be licensed under the LICENSE file in the root directory of this source tree.
