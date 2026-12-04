Feature: An Express app on Docker Compose, Podman and Kubernetes
  The builder builds on DDEV by default, and with --runtime on Docker Compose, Podman or a Kubernetes cluster. An app
  built there has the row a DDEV project has: its state, its own address and the runtime's menu, and Node.js
  serves it in Node's own image, its packages in the app's folder.

  # Each scenario drives a real project of that runtime, built with cmd-express-project.sh --runtime: the first running
  # one the workspace holds. Without one it is skipped, with the reason. In the plugin's CI the Docker Compose project is
  # the one the manifest's featuresSite builds: ci-express.

  @needs-runtime-docker @needs-platform-express
  Scenario: An Express app built on Docker Compose runs at its own address, with the DOCKER menu
    Given I am on the folder of the "docker" site
     Then the row of the "docker" site should show "Running"
      And the row of the "docker" site should link to the address of its runtime
      And the address of the "docker" site should answer
      And the row of the "docker" site should carry the "DOCKER" menu and no DDEV menu

  # The demo app's own sign-in form, served by Node.js.
  @needs-runtime-docker @needs-platform-express
  Scenario: Express on Docker Compose serves the demo app
    Given I am on the folder of the "docker" site
     When I open "/login" on the "docker" site
     Then "body" should contain text "Sign in" within 30 seconds

  @needs-runtime-podman @needs-platform-express
  Scenario: An Express app built on Podman runs at its own address, with the PODMAN menu
    Given I am on the folder of the "podman" site
     Then the row of the "podman" site should show "Running"
      And the row of the "podman" site should link to the address of its runtime
      And the address of the "podman" site should answer
      And the row of the "podman" site should carry the "PODMAN" menu and no DDEV menu

  @needs-runtime-podman @needs-platform-express
  Scenario: Express on Podman serves the demo app
    Given I am on the folder of the "podman" site
     When I open "/login" on the "podman" site
     Then "body" should contain text "Sign in" within 30 seconds

  @needs-runtime-kubernetes @needs-platform-express
  Scenario: An Express app built on Kubernetes runs at the address of its node, with the K8S menu
    Given I am on the folder of the "kubernetes" site
     Then the row of the "kubernetes" site should show "Running"
      And the row of the "kubernetes" site should link to the address of its runtime
      And the address of the "kubernetes" site should answer
      And the row of the "kubernetes" site should carry the "K8S" menu and no DDEV menu

  @needs-runtime-kubernetes @needs-platform-express
  Scenario: Express on Kubernetes serves the demo app
    Given I am on the folder of the "kubernetes" site
     When I open "/login" on the "kubernetes" site
     Then "body" should contain text "Sign in" within 30 seconds
