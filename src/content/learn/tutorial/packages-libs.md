---
title: Organize Dart code with packages and libraries
shortTitle: Packages and libraries
description: >-
  Learn how to organize your Dart code into reusable libraries and packages.
layout: learn
---

<YoutubeEmbed id="En5lVTdmZIY" title="The Dart platform" fullWidth="true"></YoutubeEmbed>

In this chapter, you'll level up from basic Dart syntax to
building command-line applications "the Dart way," embracing best practices.
You'll learn to refactor your code into reusable components by
creating a dedicated package for handling command-line arguments.

This step sets you up for building a more advanced
command-line application in future chapters,
which will integrate specialized packages for
Wikipedia logic and a robust `command_runner` framework.
This chapter helps you understand Dart libraries, export statements, and
how to structure your project for better organization and maintainability.

<SummaryCard>
title: What you'll accomplish
items:
  - title: Create a reusable Dart package
    icon: package_2
  - title: Use exports to define a public API
    icon: export_notes
  - title: Add local path dependencies
    icon: folder_code
</SummaryCard>

## Prerequisites

- Completion of Chapter 3, which covered
  asynchronous programming and HTTP requests.

## Tasks

In this chapter, you'll be
refactoring the existing `dartpedia` CLI application by
extracting the command-line argument parsing logic into
a separate package called `command_runner`.
This will improve the structure of your project,
making it more modular and maintainable.

:::note
There is a `command_runner` class that is
part of the officially maintained [`args` package]({{site.pub-pkg}}/args).
For this tutorial we're building our own `command_runner` class,
but in a real project you would likely use the class from `args`.
:::

### Task 1: Create the command_runner package

First, create a new Dart package to
house the command-line argument parsing logic.

1.  Navigate to the root directory of your project (`/dartpedia`).

1.  Run the following command in your terminal:

    ```bash
    dart create -t package command_runner
    ```

    This command creates a new directory named `command_runner` with
    the basic structure of a Dart package.
    You should now see a new folder `command_runner` in
    your project root, alongside your `cli` package.

### Task 2: Implement the CommandRunner class

Now that you have created the `command_runner` package,
add a placeholder class that will eventually
handle the command-line argument parsing logic.

1.  Open the `command_runner/lib/command_runner.dart` file.
    Remove any existing placeholder code and add the following:

    ```dart title="command_runner/lib/command_runner.dart"
    /// A simple command runner to handle command-line arguments.
    ///
    /// More extensive documentation for this library goes here.
    library;

    export 'src/command_runner_base.dart';
    // TODO: Export any other libraries intended for clients of this package.
    ```

    Highlights from the preceding code:

    - `library;` declares this file as a library,
      which defines the boundaries and public interface of
      a reusable unit of Dart code.
    - `export 'src/command_runner_base.dart';` is a crucial line that
      makes declarations from `command_runner_base.dart` available to
      other packages that import the `command_runner` package.
      Without this `export` statement, the classes and functions
      within `command_runner_base.dart` would be private to
      the `command_runner` package, and you wouldn't be able to
      use them in your `dartpedia` application.

1.  Open the file `command_runner/lib/src/command_runner_base.dart`.

1.  Remove any existing placeholder code and
    add the following `CommandRunner` class to
    `command_runner/lib/src/command_runner_base.dart`:

    ```dart title="command_runner/lib/src/command_runner_base.dart"
    class CommandRunner {
      /// Runs the command-line application logic with the given arguments.
      Future<void> run(List<String> input) async {
        print('CommandRunner received arguments: $input');
      }
    }
    ```

    Highlights from the preceding code:

    - `CommandRunner` is a class that serves as a simplified stand-in for now.
      Its `run` method currently just prints the arguments it receives.
      In later chapters, you'll expand this class to
      handle complex and configurable command parsing.
    - `Future<void>` is a return type that indicates that
      this method might perform asynchronous operations,
      but doesn't return a value.

1.  Update the generated `command_runner/example/command_runner_example.dart`
    file to use `CommandRunner` instead of the starter `Awesome` class you
    just removed:

    ```dart title="command_runner/example/command_runner_example.dart"
    import 'package:command_runner/command_runner.dart';

    void main(List<String> arguments) async {
      var runner = CommandRunner();
      await runner.run(arguments);
    }
    ```

1.  Remove the generated `command_runner/test/command_runner_test.dart` file
    by running `rm command_runner/test/command_runner_test.dart`
    (on macOS or Linux) or `del command_runner\test\command_runner_test.dart`
    (on Windows).
    `dart create` generated this file to test the placeholder `Awesome` class,
    so your project no longer needs it.

### Task 3: Add `command_runner` as a dependency

Now that you've created the `command_runner` package and
added a placeholder `CommandRunner` class, you need to
tell your `cli` application that it depends on `command_runner`.
Because the `command_runner` package is located locally within your project,
you can use a [path dependency][].

1.  Open the `cli/pubspec.yaml` file.

    :::important
    Make sure you open the correct `/dartpedia/cli/pubspec.yaml` file.
    When you created the `command_runner` package, it also came with a
    `/dartpedia/command_runner/pubspec.yaml` file.
    :::

1.  Because the `cli` package is an application package and
    isn't intended to be published to pub.dev,
    add `publish_to: none` after the `name` field.
    This helps avoid accidental publishing and
    prevents analyzer warnings about adding path dependencies.

    ```yaml title="cli/pubspec.yaml" highlightLines=2
    name: cli
    publish_to: none
    # ...
    ```

1.  Locate the `dependencies` section. Add the following lines:

    ```yaml title="cli/pubspec.yaml" highlightLines=3-4
    dependencies:
      http: ^1.3.0 # Keep your existing http dependency
      command_runner:
        path: ../command_runner # Points to your local command_runner package
    ```

    This section tells the `cli` application to
    depend on the `command_runner` package, and specifies that
    the package is located in the `../command_runner` directory
    (relative to the `cli` directory).

1.  Run `dart pub get` in the `/dartpedia/cli` directory of your terminal to
    fetch the new dependency.

[path dependency]: /tools/pub/dependencies#path-packages

### Task 4: Import and use the `command_runner` package

Now that you've added `command_runner` as a dependency,
you can import it into your `cli` application and
replace your existing argument-handling logic with
the new `CommandRunner` class.

1.  Open the `cli/bin/cli.dart` file.

1.  Add the following import statement at the top of the file, alongside
    your other imports:

    ```dart title="cli/bin/cli.dart"
    import 'package:command_runner/command_runner.dart';
    ```

    This statement imports the `command_runner` package,
    making the `CommandRunner` class available for use.

1.  **Refactor the `main` function and remove old logic:**
    Currently, your `main` function from Chapter 3 directly handles commands
    like `version`, `help`, and `wikipedia`, and then calls `searchWikipedia`.
    You'll now replace all of this custom command-handling logic with
    a single call to the new `CommandRunner` class.

    **Your `cli/bin/cli.dart` file (from Chapter 3) should
    currently look like this:**

    ```dart title="cli/bin/cli.dart"
    import 'dart:io';
    import 'package:http/http.dart' as http;
    import 'package:command_runner/command_runner.dart';

    const version = '0.0.1';

    void main(List<String> arguments) {
      if (arguments.isEmpty || arguments.first == 'help') {
        printUsage();
      } else if (arguments.first == 'version') {
        print('Dartpedia CLI version $version');
      } else if (arguments.first == 'wikipedia') {
        final inputArgs = arguments.length > 1 ? arguments.sublist(1) : null;
        searchWikipedia(inputArgs);
      } else {
        printUsage();
      }
    }

    void searchWikipedia(List<String>? arguments) async { /* ... existing logic ... */ }
    void printUsage() { /* ... existing logic ... */ }
    Future<String> getWikipediaArticle(String articleTitle) async { /* ... existing logic ... */ }
    ```

    **Now, replace the entire contents of `cli/bin/cli.dart`
    with the following updated version:**

    ```dart title="cli/bin/cli.dart"
    import 'package:command_runner/command_runner.dart';

    void main(List<String> arguments) async {
      // Create an instance of your new CommandRunner and await its execution
      var runner = CommandRunner();
      await runner.run(arguments);
    }
    ```

    Highlights from the preceding code:

    - Declaring `main` as `async` lets it use `await`.
      Because `runner.run()` returns a `Future`,
      awaiting it makes `main` explicitly wait for the runner's completion,
      ensuring clear logic order and improving error propagation.
    - `var runner = CommandRunner();` creates an instance of the
      `CommandRunner` class from your new `command_runner` package.
    - `await runner.run(arguments);` calls the `run` method on the
      `CommandRunner` instance, passing in the command-line arguments.

    Removed functions:

    - The `printUsage`, `searchWikipedia`, and `getWikipediaArticle` functions
      are now completely removed from `cli/bin/cli.dart`.
      In future chapters, you'll rebuild
      usage output in the `command_runner` package,
      the Wikipedia API calls in a new `wikipedia` package,
      and the commands that use them in the `cli` package.

### Task 5: Run the application

Now that you've refactored the code and
updated the `cli` application to use the `command_runner` package,
run the application to verify that everything
is working correctly at this stage.

1.  Open your terminal and navigate to the `cli` directory.

1.  Run the `wikipedia` command:

    ```bash
    dart run bin/cli.dart wikipedia Computer_programming
    ```

1.  Ensure that the application now
    executes without errors and print the arguments to the console,
    demonstrating that the control has
    successfully transferred to your new `command_runner` package.

    ```bash
    CommandRunner received arguments: [wikipedia, Computer_programming]
    ```

    :::tip Resolve a missing `CommandRunner` error
    If Dart reports a `Method not found: 'CommandRunner'` error
    when running `cli.dart`, ensure
    `command_runner/lib/src/command_runner_base.dart` was updated with
    the `CommandRunner` class from [Task 2][].
    :::

:::note Why the app no longer fetches articles
You moved command handling to the `command_runner` package.
For now, it prints the arguments you pass to it.
In [Chapter 12](/learn/tutorial/fetch-data), you'll build a Wikipedia API client.
In [Chapter 13](/learn/tutorial/logging), you'll register `GetArticleCommand`
so the CLI can fetch articles again.
:::

[Task 2]: #task-2-implement-the-commandrunner-class

## Review

<SummaryCard>
title: What you accomplished
subtitle: Here's a summary of what you built and learned in this lesson.
completed: true
items:
  - title: Created a reusable Dart package
    icon: package_2
    details: >-
      You used `dart create -t package command_runner` to
      scaffold a new library package intended to be used in other packages.
      Library packages are the standard way to
      organize and share reusable Dart libraries,
      both within a project workspace or published to pub.dev.
  - title: Used exports to define a public API
    icon: export_notes
    details: >-
      You added `export` statements in your library file to expose specific
      libraries and their definitions to consumers.
      If not exported from files in the `lib` root directory,
      code in `lib/src/` remains private to the package.
      This allows you to carefully craft a public API for others,
      while still having full control over the implementation details.
  - title: Added local path dependencies
    icon: folder_code
    details: >-
      You configured `pubspec.yaml` to
      depend on a local package using a path dependency.
      This enables multi-package projects where packages can
      evolve together before being published separately.
</SummaryCard>

## Quiz

<Quiz title="Check your understanding" id="packages-libs" />

## Next lesson

The next chapter covers object-oriented programming (OOP) concepts in Dart.
Create classes, constructors, and getters, and
use enums to model command-line arguments within the `command_runner` package.
