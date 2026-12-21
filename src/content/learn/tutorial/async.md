---
title: Write asynchronous code
shortTitle: Async code
description: >-
  Learn about asynchronous programming in Dart and how to make HTTP requests.
layout: learn
---

In this chapter, you'll explore asynchronous programming in Dart,
allowing your applications to perform multiple tasks concurrently.
You'll learn how to fetch data from the internet using the `http` package,
to retrieve an article summary from Wikipedia.

<SummaryCard>
title: What you'll accomplish
items:
  - title: Write asynchronous code with futures and await
    icon: sync
  - title: Install and use external packages
    icon: package_2
  - title: Fetch live data from the Wikipedia API
    icon: cloud_download
</SummaryCard>

## Prerequisites

- Completion of Chapter 2, which covered
  basic Dart syntax and command-line interaction.
  You should have a `dartpedia` project set up.
- Familiarity with the concept of APIs ([Application Programming Interfaces][])
  as a way to retrieve data.

[Application Programming Interfaces]: https://www.postman.com/what-is-an-api/

## How asynchronous code works in Dart

Dart executes your code on a single-threaded **event loop**.
If your program waited synchronously for a slow network response,
the entire application would freeze until the server replied.

Instead, asynchronous operations return a `Future`—an object representing a
value that will be available later.
When an `async` function reaches an `await` expression,
Dart pauses *only* that function without starting a new thread or
blocking the program.
While waiting for the response, Dart's event loop remains free to process
other asynchronous operations and event handlers,
resuming your function once the `Future` completes.

## Tasks

In this chapter, you will
modify the existing `dartpedia` CLI application to
fetch and display an **[article summary][]** using
the `http` package and asynchronous programming techniques.

[article summary]: http://en.wikipedia.org/api/rest_v1/#/Page%20content/get_page_summary__title_

### Task 1: Add the http dependency

Before you can make HTTP requests,
you need to add the `http` package as a
dependency to your project.

1.  Open the `dartpedia/cli/pubspec.yaml` file within your project.
    This file is called the **pubspec**, and it manages your
    Dart project's metadata, dependencies (like the `http` package), and assets.
1.  Locate the `dependencies` section.
1.  Add `http: ^1.4.0` (or the latest stable version) under `dependencies`.
    The `^` symbol allows compatible versions to be used.

    ```yaml title="cli/pubspec.yaml"
    dependencies:
      http: ^1.4.0
    ```

1.  Save the `pubspec.yaml` file.
1.  Run `dart pub get` in your terminal from the `dartpedia/cli` directory.
    This command fetches the newly added dependency and
    makes it available for use in your project.

    You should see output similar to this:

    ```bash
    Resolving dependencies...
    Downloading packages...
    + http 1.4.0
      lints 5.1.1 (6.0.0 available)
    Changed 1 dependency!
    1 package has newer versions incompatible with dependency constraints.
    Try `dart pub outdated` for more information.
    ```

### Task 2: Import the http package

Now that you've added the `http` package,
you need to import it into your Dart file to use its functionalities.

1.  Open the `cli/bin/cli.dart` file.
1.  Add the following `import` statement at the top of the file,
    along with the existing `dart:io` import:

    ```dart title="cli/bin/cli.dart"
    import 'dart:io';
    import 'package:http/http.dart' as http; // Add this line
    ```

    This line imports the `http` package and gives it the alias `http`.
    After you do this, you can refer to classes and functions within
    the `http` package using `http.` (for example, `http.Client`, `http.get`).
    The `as http` part is a standard convention to avoid naming conflicts if
    another imported library also has a similarly named class or function.

### Task 3: Implement the `getWikipediaArticle` function

Now create a new function called `getWikipediaArticle` that
handles fetching data from an external API.
This function will be `async` because
network requests are asynchronous operations.

1.  **Define the function signature:**
    Below your `main` function (and `printUsage` function),
    add the following function signature.

    ```dart title="cli/bin/cli.dart"
    // ... (your existing printUsage() function)

    Future<String> getWikipediaArticle(String articleTitle) async {
      //You'll add more code here soon
    }
    ```

    Highlights from the preceding code:

    - The `Future<String>` return type indicates that
      this function will eventually produce a `String` result,
      but not immediately, because it's an asynchronous operation.
    - The `async` keyword marks the function as asynchronous,
      allowing you to use `await` inside it.

1.  **Construct the API URL:**
    Inside your new `getWikipediaArticle` function,
    create a `Uri` object.
    The `Uri` represents the endpoint of the Wikipedia API that
    you'll be calling to get an article summary.

    Add these lines inside the `getWikipediaArticle` function:

    ```dart title="cli/bin/cli.dart"
    Future<String> getWikipediaArticle(String articleTitle) async {
      final url = Uri.https(
        'en.wikipedia.org', // Wikipedia API domain
        '/api/rest_v1/page/summary/$articleTitle', // API path for article summary
      );
      // ...
    }
    ```

1.  **Make the HTTP request and handle the response:**
    Now, use the top-level `get` function from `package:http` to
    make an HTTP `GET` request to the URL you just constructed.
    The `await` keyword pauses the execution of `getWikipediaArticle` until
    the `get` call completes and returns an `http.Response` object.

    Wikipedia requires each request to include a `User-Agent` header that
    identifies your app and provides a way to contact you,
    so pass one using the `headers` argument.
    Requests without a descriptive `User-Agent` header
    might fail with a `403` status code.
    In the following code, replace `your-email@example.com` with
    your own email address or website.
    To learn more, check out the Wikimedia Foundation's [User-Agent policy][].

    After the request completes, check the `response.statusCode` to
    ensure the request was successful (a status code of `200` means OK).
    If successful, return the `response.body`, which
    contains the fetched data (in this case, raw JSON).
    If the request fails, return an informative error message.

    Add these lines after the `Uri` construction within `getWikipediaArticle`:

    ```dart title="cli/bin/cli.dart"
    Future<String> getWikipediaArticle(String articleTitle) async {
      final url = Uri.https(
        'en.wikipedia.org',
        '/api/rest_v1/page/summary/$articleTitle',
      );
      // Make the HTTP request
      final response = await http.get(
        url,
        headers: {'User-Agent': 'Dartpedia/0.1 (your-email@example.com)'},
      );

      if (response.statusCode == 200) {
        return response.body; // Return the response body if successful
      }

      // Return an error message if the request failed
      return 'Error: Failed to fetch article "$articleTitle". Status code: ${response.statusCode}';
    }
    ```

[User-Agent policy]: https://foundation.wikimedia.org/wiki/Policy:User-Agent_policy

### Task 4: Integrate the API call into searchWikipedia

You'll integrate the API call into `searchWikipedia`.
This function will house the core logic for handling the `wikipedia` command.

1.  **Update `searchWikipedia` to use `async`:**
    Locate your `searchWikipedia` function and
    update its signature to be `async` as it will now
    perform asynchronous operations.

    Your `searchWikipedia` function should now look like this:

    ```dart title="cli/bin/cli.dart"
    // ... (your existing main function)

    void searchWikipedia(List<String>? arguments) async { // Added 'async'
      final String articleTitle;

      // If the user didn't pass in arguments, request an article title.
      if (arguments == null || arguments.isEmpty) {
        print('Please provide an article title.');
        // Read input and provide a default empty string if the input is null.
        articleTitle = stdin.readLineSync() ?? '';
      } else {
        // Otherwise, join the arguments into a single string.
        articleTitle = arguments.join(' ');
      }

      print('Looking up articles about "$articleTitle". Please wait.');
      print('Here ya go!');
      print('(Pretend this is an article about "$articleTitle")');
    }

    // ... (your existing printUsage() function)
    ```

    Highlights from the preceding code:

    - `void searchWikipedia(List<String>? arguments) async`:
      The function is now `async`.
      This is essential because it will call `getWikipediaArticle`, which
      is an `async` function itself and will need to `await` its result.

1.  **Reject `null` or empty string input:**
    Right now, if the user runs `dart bin/cli.dart search` and
    presses <kbd>Enter</kbd> without typing a title,
    `stdin.readLineSync()` returns an empty string.
    If the user presses <kbd>Control</kbd>+<kbd>D</kbd> or
    <kbd>Control</kbd>+<kbd>Z</kbd> to send an end-of-file (EOF) signal,
    `stdin.readLineSync()` returns `null`,
    and `?? ''` falls back to an empty string.
    In either case, the CLI makes a pretend request to Wikipedia
    with an empty string as the article title.

    Replace the `?? ''` fallback with a check that prints a message
    and exits the function when no valid input is given.

    ```dart title="cli/bin/cli.dart"
    void searchWikipedia(List<String>? arguments) async {
      final String articleTitle;

      if (arguments == null || arguments.isEmpty) {
        print('Please provide an article title.');
        // Read input without the `?? ''` fallback.
        final inputFromStdin = stdin.readLineSync();
        if (inputFromStdin == null || inputFromStdin.isEmpty) {
          print('No article title provided. Exiting.');
          return; // Exit the function if there's no valid input.
        }
        articleTitle = inputFromStdin;
      } else {
        // Otherwise, join the arguments into a single string.
        articleTitle = arguments.join(' ');
      }

      print('Looking up articles about "$articleTitle". Please wait.');
      print('Here ya go!');
      print('(Pretend this is an article about "$articleTitle")');
    }
    ```

1.  **Call `getWikipediaArticle` and print the result:**
    Replace the two placeholder `print` lines at the end of `searchWikipedia`
    with a call to `getWikipediaArticle` and a single `print` of the result.

    ```dart title="cli/bin/cli.dart"
    void searchWikipedia(List<String>? arguments) async {
      final String articleTitle;

      if (arguments == null || arguments.isEmpty) {
        print('Please provide an article title.');
        final inputFromStdin = stdin.readLineSync();
        if (inputFromStdin == null || inputFromStdin.isEmpty) {
          print('No article title provided. Exiting.');
          return;
        }
        articleTitle = inputFromStdin;
      } else {
        articleTitle = arguments.join(' ');
      }

      print('Looking up articles about "$articleTitle". Please wait.');

      // Call the API and await the result.
      var articleContent = await getWikipediaArticle(articleTitle);
      print(articleContent); // Print the full article response (raw JSON for now)
    }
    ```

    Highlights from the preceding code:

    - `await getWikipediaArticle(articleTitle)`:
      Because `getWikipediaArticle` is an `async` function,
      you need to `await` its result.
      This pauses the `searchWikipedia` function until the
      `Future<String>` returned by `getWikipediaArticle` resolves into
      a `String` containing the article's contents.
    - `print(articleContent)`:
      Prints the fetched article summary as a raw JSON string to the console.

### Task 5: Update main to call searchWikipedia

Finally, update your `main` function to
call the new `searchWikipedia` function when
the `wikipedia` command is used.

1.  Locate the `else if` block in your `main` function that
    currently handles the `search` command.
    Change the command name from `search` to `wikipedia` and
    update the function call.

    In the sample code, `main` does _not_ `await` the call to `searchWikipedia`,
    meaning `main` itself does not need to be marked `async`.

    Your `main` function should now look like this:

    ```dart title="cli/bin/cli.dart"
    // ... (existing const version declaration and printUsage function)

    void main(List<String> arguments) {
      if (arguments.isEmpty || arguments.first == 'help') {
        printUsage();
      } else if (arguments.first == 'version') {
        print('Dartpedia CLI version $version');
      } else if (arguments.first == 'wikipedia') { // Changed to 'wikipedia'
        // Pass all arguments *after* 'wikipedia' to searchWikipedia
        final inputArgs = arguments.length > 1 ? arguments.sublist(1) : null;
        searchWikipedia(inputArgs); // Call searchWikipedia (no 'await' needed here for main)
      } else {
        printUsage(); // Catch all for any unrecognized command.
      }
    }
    ```

    - `arguments.sublist(1)`:
      This extracts all elements from the `arguments` list,
      starting from the second element (index 1).
      This effectively removes the `wikipedia` command itself,
      so `searchWikipedia` only receives the actual article title arguments.
    - `searchWikipedia(inputArgs)`:
      This calls `searchWikipedia` directly.
      Since `main` doesn't need to
      do anything after `searchWikipedia` completes,
      you don't need to `await` it from `main`.
      Therefore `main` doesn't need to be `async`.

### Task 6: Run the application

Now that you've implemented the `http` request and
integrated it into your application, test it out.

1.  Open your terminal and run the following command:

    ```bash
    dart run bin/cli.dart wikipedia "Dart_(programming_language)"
    ```

1.  Check to make sure that the application fetched
    the summary of the "Dart" article from the Wikipedia API and
    print the raw JSON response to the console.
    You might see something like:

    ```bash
    Looking up articles about "Dart_(programming_language)". Please wait.
    {
      "type": "standard",
      "title": "Dart (programming language)",
      "displaytitle": "<span class=\"mw-page-title-main\">Dart (programming language)</span>",
      "namespace": {
          "id": 0,
          "text": ""
        }

      // ... (rest of the JSON output will be present but truncated here)

    }
    ```
1.  Next, try running without arguments.
    For example, when prompted, enter "Flutter_(software)".

    ```bash
    dart run bin/cli.dart wikipedia
    ```

    ```bash
    Please provide an article title.
    Flutter_(software)
    Looking up articles about "Flutter_(software)". Please wait.
    {
      "type": "standard",
      "title": "Flutter (software)",
      "displaytitle": "<span class=\"mw-page-title-main\">Flutter (software)</span>",
      "namespace": {
          "id": 0,
          "text": ""
      }

    // ... (rest of the JSON output will be present but truncated here)

    }
    ```
    You have now successfully implemented the basic `wikipedia` command that
    fetches real data from an external API!

## Review

<SummaryCard>
title: What you accomplished
subtitle: Here's a summary of what you built and learned in this lesson.
completed: true
items:
  - title: Mastered futures, async, and await
    icon: sync
    details: >-
      You learned that `Future` represents a value that will be available later.
      The `async` keyword marks functions as asynchronous, and
      `await` pauses execution until a `Future` completes.
  - title: Added the http package as a dependency
    icon: package_2
    details: >-
      You modified `pubspec.yaml` to add the `http` package,
      ran `dart pub get` to fetch it, and imported it with an alias (`as http`).
      You can follow these steps to add any external package from pub.dev.
  - title: Fetched live data from Wikipedia
    icon: cloud_download
    details: >-
      You built `getWikipediaArticle()` to
      make HTTP GET requests using the `get` function from `package:http`, constructed URIs,
      checked status codes, and returned the response body.
      Your CLI now fetches real data from the web!
</SummaryCard>

## Quiz

<Quiz title="Check your understanding" id="async" />

## Next lesson

In the next chapter, you'll focus on
organizing our code into reusable libraries and packages.
You'll refactor your application to
improve its structure and maintainability by
creating a separate package for handling command-line arguments.
